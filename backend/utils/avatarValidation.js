// The app sends small, metadata-free, square JPEG thumbnails. Keep the
// decoded size and dimensions bounded before writing them to the database.
export const MAX_AVATAR_BYTES = 48 * 1024;
export const MAX_AVATAR_BASE64 = 64 * 1024;

export function validAvatar(value) {
  if (value === null) return true; // explicit removal
  if (typeof value !== 'string' || value.length === 0 ||
      value.length > MAX_AVATAR_BASE64 || value.length % 4 !== 0 ||
      !/^[A-Za-z0-9+/]+={0,2}$/.test(value)) return false;

  const b = Buffer.from(value, 'base64');
  if (b.length < 16 || b.length > MAX_AVATAR_BYTES ||
      b.toString('base64') !== value || b[0] !== 0xff || b[1] !== 0xd8 ||
      b[b.length - 2] !== 0xff || b[b.length - 1] !== 0xd9) return false;

  // Walk length-delimited JPEG header segments. Require one supported
  // frame and a scan header. This is not a full entropy/JPEG decoder.
  let offset = 2;
  let frame = false;
  const frames = new Set([0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7, 0xc9,
    0xca, 0xcb, 0xcd, 0xce, 0xcf]);
  while (offset < b.length - 2) {
    if (b[offset++] !== 0xff) return false;
    while (b[offset] === 0xff) offset++;
    const marker = b[offset++];
    if (marker === 0x00 || marker === 0xd8 || marker === 0xd9 ||
        (marker >= 0xd0 && marker <= 0xd7) || marker === 0x01 ||
        offset + 2 > b.length - 2) return false;
    const length = b.readUInt16BE(offset);
    if (length < 2 || offset + length > b.length - 2) return false;
    if (frames.has(marker)) {
      if (frame || ![0xc0, 0xc2].includes(marker) || length < 8) return false;
      const height = b.readUInt16BE(offset + 3);
      const width = b.readUInt16BE(offset + 5);
      const components = b[offset + 7];
      if (b[offset + 2] !== 8 || width < 1 || height < 1 ||
          width > 256 || height > 256 ||
          ![1, 3].includes(components) || length !== 8 + 3 * components) {
        return false;
      }
      frame = true;
    }
    if (marker === 0xda) {
      const components = b[offset + 2];
      return frame && components >= 1 && components <= 3 &&
        length === 6 + 2 * components && offset + length < b.length - 2;
    }
    offset += length;
  }
  return false;
}
