// Shrinks a picked তথ্য photo before it is queued (BR-36): long edge ≤ 1600 px, JPEG quality 0.8.
// Needs a real canvas, so it is checked by hand (plan Task 9), not in jsdom.

export const PHOTO_MAX_EDGE = 1600;
export const PHOTO_MAX_BYTES = 2_000_000;

function loadImage(file: Blob): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.onload = () => { URL.revokeObjectURL(url); resolve(img); };
    img.onerror = () => { URL.revokeObjectURL(url); reject(new Error('bad_image')); };
    img.src = url;
  });
}

export async function shrinkImage(file: Blob): Promise<Blob> {
  const img = await loadImage(file);
  const scale = Math.min(1, PHOTO_MAX_EDGE / Math.max(img.naturalWidth, img.naturalHeight));
  const width = Math.max(1, Math.round(img.naturalWidth * scale));
  const height = Math.max(1, Math.round(img.naturalHeight * scale));
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d');
  if (!ctx) throw new Error('bad_image');
  ctx.fillStyle = '#ffffff';
  ctx.fillRect(0, 0, width, height);
  ctx.drawImage(img, 0, 0, width, height);
  return new Promise((resolve, reject) => canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('bad_image'))), 'image/jpeg', 0.8));
}
