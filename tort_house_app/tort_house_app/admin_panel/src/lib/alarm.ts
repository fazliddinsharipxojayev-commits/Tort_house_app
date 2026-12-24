// Yangi buyurtma signali: qabul qilinmaguncha to‘xtamay chaladi.

let audio: AudioContext | null = null;
let ring: AudioBufferSourceNode | null = null;
let sample: AudioBuffer | null = null;
const listeners = new Set<() => void>();

function changed() {
  for (const listener of listeners) listener();
}

/** Brauzer tovushga faqat sahifa bir marta bosilgandan keyin ruxsat beradi. */
export function unlockAudio() {
  try {
    if (!audio) {
      audio = new AudioContext();
      audio.onstatechange = changed;
    }
    if (audio.state !== "running") void audio.resume();
  } catch {
    audio = null;
  }
}

export function audioReady() {
  return audio?.state === "running";
}

export function onAudioChange(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

/** Ikki ohangli keskin qo‘ng‘iroq: 1,3 soniya chaladi, 0,7 soniya jim. */
function makeSample(context: AudioContext) {
  const rate = context.sampleRate;
  const buffer = context.createBuffer(1, Math.round(rate * 2), rate);
  const data = buffer.getChannelData(0);
  const note = 0.13;
  for (let index = 0; index < rate * 1.3; index++) {
    const time = index / rate;
    const step = Math.floor(time / note);
    const inside = time - step * note;
    const pitch = 2 * Math.PI * (step % 2 ? 1320 : 990) * time;
    // Quloq eng yaxshi eshitadigan 2–4 kHz ohanglar qo‘shilgan: shovqinda ham bilinadi.
    const wave = Math.sin(pitch) + 0.75 * Math.sin(3 * pitch) + 0.35 * Math.sin(5 * pitch);
    const edge = Math.min(1, inside / 0.004, (note - inside) / 0.008);
    data[index] = Math.tanh(wave * 1.8) * 0.98 * Math.max(0, edge);
  }
  return buffer;
}

export function startRing(loop = true) {
  if (!audio) return;
  if (ring && loop) return;
  stopRing();
  sample ??= makeSample(audio);
  const source = audio.createBufferSource();
  source.buffer = sample;
  source.loop = loop;
  source.connect(audio.destination);
  source.onended = () => {
    if (ring === source) ring = null;
  };
  source.start();
  ring = source;
}

export function stopRing() {
  const source = ring;
  ring = null;
  try {
    source?.stop();
  } catch {
    // Allaqachon to‘xtagan.
  }
}

/**
 * Oyna orqada tursa, brauzer oddiy taymerni daqiqada birga sekinlashtiradi.
 * Alohida oqimdagi taymerga bu cheklov tegmaydi, buyurtma kechikmaydi.
 */
export function steadyInterval(run: () => void, ms: number) {
  try {
    const url = URL.createObjectURL(
      new Blob([`setInterval(() => postMessage(0), ${ms})`], { type: "text/javascript" }),
    );
    const worker = new Worker(url);
    let backup: ReturnType<typeof setInterval> | undefined;
    worker.onmessage = run;
    worker.onerror = () => {
      backup ??= setInterval(run, ms);
    };
    return () => {
      worker.terminate();
      clearInterval(backup);
      URL.revokeObjectURL(url);
    };
  } catch {
    const timer = setInterval(run, ms);
    return () => clearInterval(timer);
  }
}
