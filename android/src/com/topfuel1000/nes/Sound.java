package com.topfuel1000.nes;

import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioTrack;

/**
 * Feeds the speaker without ever blocking the game loop. The video clock sets the pace, so the
 * number of samples made per frame is nudged (by under 1%) to hold the queue at a steady length.
 */
final class Sound {
    private final int rate, target;
    private final AudioTrack track;
    private long written;
    private double fill;

    Sound(int rate) {
        this.rate = rate;
        int min = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT) / 2;
        target = Math.max(min, rate / 20);
        track = new AudioTrack.Builder()
            .setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
            .setAudioFormat(new AudioFormat.Builder().setSampleRate(rate).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
            .setBufferSizeInBytes(target * 2 * 3).setTransferMode(AudioTrack.MODE_STREAM).build();
        if (track.getState() != AudioTrack.STATE_INITIALIZED) { track.release(); throw new IllegalStateException("no audio"); }
        prime();
        track.play();
    }

    private void prime() {
        short[] quiet = new short[target];
        written += Math.max(0, track.write(quiet, 0, quiet.length, AudioTrack.WRITE_NON_BLOCKING));
        fill = target;
    }

    /** Sample rate the emulator should produce for a game running at the given frame rate. */
    double sourceRate(double fps) {
        double err = Math.max(-1, Math.min(1, (target - fill) / target));
        return rate * (Nes.FPS / fps) * (1 + 0.008 * err);
    }

    void write(short[] samples, int n) {
        long queued = written - (track.getPlaybackHeadPosition() & 0xFFFFFFFFL);
        if (queued <= 0) prime();                // ran dry (a stall): rebuild the cushion
        else fill += (queued - fill) * 0.05;
        written += Math.max(0, track.write(samples, 0, n, AudioTrack.WRITE_NON_BLOCKING));
    }

    void close() { track.pause(); track.flush(); track.release(); }
}
