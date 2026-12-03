#!/usr/bin/env python3
"""Stream raw mono 48 kHz Q1.15 PCM to Nexys A7 over USB-UART."""
import argparse,time
from pathlib import Path
import numpy as np
import serial
from protocol import audio_packet,SAMPLES_PER_PACKET

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("pcm",help="raw signed int16 little-endian mono PCM")
    ap.add_argument("--port",required=True,help="macOS e.g. /dev/cu.usbserial-XXXX")
    ap.add_argument("--baud",type=int,default=2_000_000)
    args=ap.parse_args()
    samples=np.fromfile(args.pcm,dtype="<i2")
    pad=(-len(samples))%SAMPLES_PER_PACKET
    if pad: samples=np.pad(samples,(0,pad))
    ser=serial.Serial(args.port,args.baud,timeout=1,write_timeout=2)
    try:
        print(f"Streaming {len(samples)} samples at 48 kHz; Ctrl-C to stop")
        block_period=SAMPLES_PER_PACKET/48000.0
        for i in range(0,len(samples),SAMPLES_PER_PACKET):
            t0=time.perf_counter()
            ser.write(audio_packet(samples[i:i+SAMPLES_PER_PACKET]))
            ser.flush()
            remain=block_period-(time.perf_counter()-t0)
            if remain>0: time.sleep(remain)
    finally: ser.close()
if __name__=="__main__": main()
