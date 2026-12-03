"""SONORA UART packet protocol v1."""
SYNC=b"\xA5\x5A"
TYPE_AUDIO=0x01
TYPE_GAINS=0x02
SAMPLES_PER_PACKET=256

def audio_packet(samples):
    import numpy as np
    a=np.asarray(samples,dtype="<i2")
    if a.size!=SAMPLES_PER_PACKET: raise ValueError("Audio packet must contain 256 samples")
    return SYNC+bytes([TYPE_AUDIO])+a.tobytes()

def gain_packet(gains_db):
    if len(gains_db)!=5: raise ValueError("Need five gain values")
    codes=[]
    for g in gains_db:
        gi=int(g)
        if gi < -5 or gi > 5: raise ValueError("Gain must be -5..+5 dB")
        codes.append(gi+5)
    return SYNC+bytes([TYPE_GAINS])+bytes(codes)
