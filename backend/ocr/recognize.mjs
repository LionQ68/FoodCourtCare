import { createWorker } from 'tesseract.js';
import eng from '@tesseract.js-data/eng/index.js';
import tha from '@tesseract.js-data/tha/index.js';
import { copyFile, mkdir, readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const cache = join(dirname(fileURLToPath(import.meta.url)), '.cache');
let worker;
try {
  await mkdir(cache, { recursive: true });
  for (const language of [eng, tha]) {
    await copyFile(join(language.langPath, `${language.code}.traineddata.gz`), join(cache, `${language.code}.traineddata.gz`));
  }
  // Language data is installed locally. No image or OCR text is sent to any API.
  worker = await createWorker('eng+tha', 1, { langPath: cache, cachePath: cache, gzip: true, logger: () => {} });
  if (process.argv[2] === '--check') {
    process.stdout.write(JSON.stringify({ ready: true, languages: ['eng', 'tha'], bank_verified: false }));
  } else {
    const image = await readFile(process.argv[2]);
    const { data } = await worker.recognize(image);
    process.stdout.write(JSON.stringify({ text: data.text, confidence: data.confidence }));
  }
} catch {
  process.stderr.write('Local OCR failed. Check Node.js, language assets and image format.');
  process.exitCode = 1;
} finally {
  if (worker) await worker.terminate();
}
