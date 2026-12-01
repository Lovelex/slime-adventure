import { MAX_MASS, type SimEvent } from '../sim';

/**
 * Sintetizador procedural retrô via Web Audio API (zero arquivos/bibliotecas externas).
 * Gera sons curtos para pulo, gosma deixada, sucção ao limpar, 1 pixel, finais e UI.
 */
export class SfxSynth {
  private ctx: AudioContext | null = null;
  private lastStepAudioMs = 0;

  private ensureContext(): AudioContext | null {
    if (typeof window === 'undefined') return null;
    if (!this.ctx) {
      const AudioCtor =
        window.AudioContext ??
        (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (!AudioCtor) return null;
      this.ctx = new AudioCtor();
    }
    if (this.ctx.state === 'suspended') {
      void this.ctx.resume();
    }
    return this.ctx;
  }

  unlock(): void {
    this.ensureContext();
  }

  private playTone(
    type: OscillatorType,
    freqStart: number,
    freqEnd: number,
    durationSec: number,
    gainPeak: number,
    delaySec = 0,
  ): void {
    const ctx = this.ensureContext();
    if (!ctx || ctx.state !== 'running') return;

    const t0 = ctx.currentTime + delaySec;
    const t1 = t0 + durationSec;

    const osc = ctx.createOscillator();
    const gain = ctx.createGain();

    osc.type = type;
    osc.frequency.setValueAtTime(freqStart, t0);
    osc.frequency.exponentialRampToValueAtTime(Math.max(20, freqEnd), t1);

    gain.gain.setValueAtTime(0.0001, t0);
    gain.gain.linearRampToValueAtTime(gainPeak, t0 + Math.min(0.012, durationSec * 0.25));
    gain.gain.exponentialRampToValueAtTime(0.0001, t1);

    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(t0);
    osc.stop(t1 + 0.01);
  }

  playUiClick(): void {
    this.playTone('square', 520, 680, 0.045, 0.05);
  }

  playRestart(): void {
    this.playTone('triangle', 320, 540, 0.08, 0.07, 0);
    this.playTone('triangle', 540, 720, 0.08, 0.06, 0.05);
  }

  playFromSimEvents(events: readonly SimEvent[]): void {
    const now = performance.now();

    for (const ev of events) {
      if (ev.kind === 'jumped') {
        const base = 240 + (1 - ev.massRatio) * 140;
        this.playTone('triangle', base, base * 1.9, 0.11, 0.09);
      } else if (ev.kind === 'landed') {
        if (ev.impact > 70) {
          this.playTone('sine', 165, 95, 0.06, 0.07);
        }
      } else if (ev.kind === 'dropped_goo') {
        if (now - this.lastStepAudioMs > 55) {
          this.lastStepAudioMs = now;
          const ratio = ev.remainingMass / MAX_MASS;
          const pitch = 210 + (1 - ratio) * 190;
          this.playTone('sine', pitch, pitch * 0.72, 0.045, 0.045);
        }
      } else if (ev.kind === 'cleaned_goo') {
        if (now - this.lastStepAudioMs > 45) {
          this.lastStepAudioMs = now;
          const ratio = ev.newMass / MAX_MASS;
          const pitch = 320 + ratio * 300;
          this.playTone('triangle', pitch * 0.82, pitch * 1.18, 0.055, 0.065);
        }
      } else if (ev.kind === 'entered_last_pixel') {
        this.playTone('square', 660, 880, 0.07, 0.06, 0);
        this.playTone('square', 880, 520, 0.11, 0.06, 0.07);
      } else if (ev.kind === 'dissolved_last_pixel') {
        this.playTone('triangle', 580, 140, 0.18, 0.09, 0);
        this.playTone('sine', 260, 180, 0.08, 0.06, 0.18);
      } else if (ev.kind === 'ending_unlocked') {
        const notes =
          ev.id === 'the_last_pixel'
            ? [392, 493.88, 587.33, 523.25]
            : [440, 554.37, 659.25, 880];
        notes.forEach((freq, idx) => {
          this.playTone('square', freq, freq * 1.01, 0.11, 0.055, idx * 0.09);
        });
      }
    }
  }
}
