%% FIVE-BAND FPGA AUDIO EQUALIZER: FINAL FILTER DESIGN
% Four cumulative Kaiser low-pass prototypes form five complementary bands.
% Requires MATLAB Signal Processing Toolbox (fir1, kaiser, freqz).
clear; close all; clc;

Fs = 48000; Fnyq = Fs/2; Astop_dB = 50; beta = 4.5335;
W = 16; F = 15; qScale = 2^F; Nfft = 2^17;

% Revised design edges (Hz); cutoff is midpoint, transition width is fs-fp.
passEdge = [120 500 1500 5000];
stopEdge = [320 900 3000 9000];
cutoffHz = (passEdge + stopEdge)/2;
transitionBW = stopEdge-passEdge;
bandCentres = [100 400 1000 4000 10000];

orders = [750 372 94 36];
names = {'LP1','LP2','LP3','LP4'};
Dnatural = orders/2;
Dcommon = max(Dnatural);
Dextra = Dcommon-Dnatural;

rootDir = fileparts(fileparts(mfilename('fullpath')));
if isempty(rootDir), rootDir = pwd; end
coeffDir = fullfile(rootDir,'coefficients');
resultDir = fullfile(rootDir,'results');
if ~exist(coeffDir,'dir'), mkdir(coeffDir); end
if ~exist(resultDir,'dir'), mkdir(resultDir); end

B = cell(1,4); Bq = cell(1,4); Bint = cell(1,4);
taps = orders+1;
for k = 1:4
    win = kaiser(taps(k),beta);
    B{k} = fir1(orders(k),cutoffHz(k)/Fnyq,'low',win,'scale');
    B{k} = B{k}(:).';
    q = round(B{k}*qScale);
    q = min(2^(W-1)-1,max(-2^(W-1),q));
    Bint{k} = int32(q);
    Bq{k} = double(Bint{k})/qScale;

    assert(mod(taps(k),2)==1,'Odd tap count required.');
    assert(max(abs(Bq{k}-fliplr(Bq{k})))==0,'Quantised symmetry failure.');

    writeMem(fullfile(coeffDir,[names{k} '_FULL.mem']),Bint{k});
    writeMem(fullfile(coeffDir,[names{k} '.mem']),Bint{k}(1:(taps(k)+1)/2));
    writeCoe(fullfile(coeffDir,[names{k} '.coe']),Bint{k});
    writematrix([(0:taps(k)-1).',B{k}(:),Bq{k}(:),double(Bint{k}(:))], ...
        fullfile(coeffDir,[names{k} '_coefficients.csv']));
end

% Align prototype impulse responses to the common 375-sample delay.
% Dextra is an output delay, NOT additional coefficient taps.
Naligned = Dcommon+max(orders)+1;
La = zeros(4,Naligned);
for k=1:4
    first = Dextra(k)+1;
    La(k,first:first+taps(k)-1)=Bq{k};
end
xd=zeros(1,Naligned); xd(Dcommon+1)=1;
H=cell(1,5);
H{1}=La(1,:); H{2}=La(2,:)-La(1,:);
H{3}=La(3,:)-La(2,:); H{4}=La(4,:)-La(3,:);
H{5}=xd-La(4,:);

% Quantised complementary reconstruction check.
hSum=zeros(1,Naligned);
for k=1:5, hSum=hSum+H{k}; end
impulseError=max(abs(hSum-xd));

% Frequency responses, full 0..Nyquist range.
f=[];
magFloat=zeros(4,Nfft); magQ=zeros(4,Nfft);
phaseFloat=zeros(4,Nfft); phaseQ=zeros(4,Nfft);
passRipple=zeros(4,1); stopAtten=zeros(4,1);
maxCoeff=zeros(4,1); maxQerr=zeros(4,1); dcGain=zeros(4,1);
for k=1:4
    [hf,fHz]=freqz(B{k},1,Nfft,Fs);
    hq=freqz(Bq{k},1,Nfft,Fs);
    f=fHz(:).';
    magFloat(k,:)=20*log10(max(abs(hf(:).'),1e-12));
    magQ(k,:)=20*log10(max(abs(hq(:).'),1e-12));
    phaseFloat(k,:)=unwrap(angle(hf(:).'))*180/pi;
    phaseQ(k,:)=unwrap(angle(hq(:).'))*180/pi;
    pb=fHz<=passEdge(k); sb=fHz>=stopEdge(k);
    passRipple(k)=max(magQ(k,pb))-min(magQ(k,pb));
    stopAtten(k)=-max(magQ(k,sb));
    maxCoeff(k)=max(abs(B{k}));
    maxQerr(k)=max(abs(B{k}-Bq{k}));
    dcGain(k)=sum(Bq{k});
    fprintf('%s: %d taps, PB ripple %.5f dB, SB attenuation %.5f dB, max Q error %.8g\n', ...
        names{k},taps(k),passRipple(k),stopAtten(k),maxQerr(k));
end

% Save a concise numerical results table.
T=table(names(:),passEdge(:),stopEdge(:),cutoffHz(:),transitionBW(:), ...
    orders(:),taps(:),Dnatural(:),Dextra(:),passRipple,stopAtten,maxCoeff,maxQerr,dcGain, ...
    'VariableNames',{'Prototype','PassEdge_Hz','StopEdge_Hz','Cutoff_Hz', ...
    'TransitionBW_Hz','Order','Taps','NaturalDelay','ExtraDelay', ...
    'Q15PassRipple_dB','Q15StopAtten_dB','MaxAbsCoeff','MaxCoeffError','Q15DCGain'});
writetable(T,fullfile(resultDir,'filter_design_results.csv'));

% Four prototype magnitude plots (floating point and Q1.15).
fig=figure('Color','w','Name','Four LP magnitude responses');
for k=1:4
    subplot(2,2,k);
    plot(f,magFloat(k,:),'LineWidth',1); hold on;
    plot(f,magQ(k,:),'--','LineWidth',0.9);
    xline(passEdge(k),':k','Pass edge'); xline(stopEdge(k),':r','Stop edge');
    yline(-Astop_dB,'--r','-50 dB target');
    grid on; xlim([0 Fnyq]); ylim([-100 5]);
    xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
    title(sprintf('%s, fc=%g Hz, %d taps',names{k},cutoffHz(k),taps(k)));
    legend('Floating point','Q1.15','Location','southwest');
end
sgtitle('Four Kaiser low-pass prototypes: magnitude');
saveas(fig,fullfile(resultDir,'four_prototypes_magnitude.png'));

% Four prototype unwrapped phase plots.
fig=figure('Color','w','Name','Four LP phase responses');
for k=1:4
    subplot(2,2,k);
    plot(f,phaseFloat(k,:),'LineWidth',1); hold on;
    plot(f,phaseQ(k,:),'--','LineWidth',0.9);
    grid on; xlim([0 Fnyq]); xlabel('Frequency (Hz)');
    ylabel('Unwrapped phase (degrees)'); title(names{k});
    legend('Floating point','Q1.15','Location','best');
end
sgtitle('Four Kaiser low-pass prototypes: unwrapped phase');
saveas(fig,fullfile(resultDir,'four_prototypes_phase.png'));

% Five complementary band magnitude responses.
fig=figure('Color','w','Name','Complementary band responses');
for k=1:5
    hk=freqz(H{k},1,Nfft,Fs);
    subplot(3,2,k);
    plot(f,20*log10(max(abs(hk(:).'),1e-12)),'LineWidth',1);
    grid on; xlim([0 Fnyq]); ylim([-100 5]);
    xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
    title(sprintf('Derived band H%d',k));
end
sgtitle('Five complementary band magnitude responses');
saveas(fig,fullfile(resultDir,'five_complementary_bands_magnitude.png'));

% Frequency-domain sum check: sum(H_i) should equal z^(-Dcommon).
Htotal=zeros(1,Nfft);
for k=1:5, Htotal=Htotal+freqz(H{k},1,Nfft,Fs).'; end
freqError=max(abs(Htotal-exp(-1j*2*pi*f*Dcommon/Fs)));
fprintf('\nComplementary impulse max error: %.12g\n',impulseError);
fprintf('Complementary frequency max complex error: %.12g\n',freqError);

% Example user-selected gain curve; arbitrary settings are not guaranteed flat.
gain_dB=[5 0 -3 2 0];
G=10.^(gain_dB/20);
Heq=zeros(1,Nfft);
for k=1:5, Heq=Heq+G(k)*freqz(H{k},1,Nfft,Fs).'; end
fig=figure('Color','w','Name','Example EQ response');
plot(f,20*log10(max(abs(Heq),1e-12)),'LineWidth',1.2);
grid on; xlim([0 Fnyq]); xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
title('Example equalizer: [+5, 0, -3, +2, 0] dB');
saveas(fig,fullfile(resultDir,'example_equalizer_response.png'));

save(fullfile(coeffDir,'filter_bank_design.mat'),'Fs','Astop_dB','beta', ...
    'passEdge','stopEdge','cutoffHz','transitionBW','bandCentres','orders', ...
    'taps','Dnatural','Dcommon','Dextra','B','Bq','Bint','H','gain_dB','G');
fid=fopen(fullfile(coeffDir,'MANIFEST.txt'),'w');
fprintf(fid,'Fs=48000 Hz; Kaiser beta=4.5335; stopband target=50 dB\n');
fprintf(fid,'Coefficient format: signed 16-bit Q1.15, round-to-nearest\n');
fprintf(fid,'LP1: 751 taps, unique half 376\nLP2: 373 taps, unique half 187\n');
fprintf(fid,'LP3: 95 taps, unique half 48\nLP4: 37 taps, unique half 19\n');
fprintf(fid,'Common delay=375 samples=7.8125 ms\n');
fprintf(fid,'Alignment delays are separate output delay pipelines.\n');
fclose(fid);
fprintf('\nCoefficient files: %s\nResponse plots/results: %s\n',coeffDir,resultDir);

function writeMem(filename,x)
    fid=fopen(filename,'w'); if fid<0, error('Cannot write %s',filename); end
    u=uint16(mod(double(x(:)),65536));
    fprintf(fid,'%04X\n',u); fclose(fid);
end

function writeCoe(filename,x)
    fid=fopen(filename,'w'); if fid<0, error('Cannot write %s',filename); end
    fprintf(fid,'memory_initialization_radix=16;\nmemory_initialization_vector=\n');
    u=uint16(mod(double(x(:)),65536));
    for n=1:numel(u)
        if n<numel(u), sep=',\n'; else, sep=';\n'; end
        fprintf(fid,'%04X%s',u(n),sep);
    end
    fclose(fid);
end
