import { mkdir } from 'node:fs/promises'
import sharp from 'sharp'

// The repository's committed 512px CCG World mark is the single source of truth.
// Upscale into Capacitor Assets' required 1024px square logo source.
await mkdir('assets', { recursive: true })
await sharp('public/logo.png')
  .resize(1024, 1024, {
    fit: 'contain',
    background: { r: 0, g: 178, b: 80, alpha: 1 },
  })
  .png()
  .toFile('assets/logo.png')

console.log('Prepared 1024x1024 CCG World icon source at assets/logo.png')
