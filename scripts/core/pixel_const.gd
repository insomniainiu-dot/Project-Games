class_name PixelConst
extends RefCounted
## Global pixel-art constants for the HD-2D derelict pipeline.
## 32 px = 1 m. Every Sprite3D / AnimatedSprite3D uses SIZE as pixel_size.

const PPU := 32               ## pixels per metre
const SIZE := 1.0 / PPU       ## pixel_size for all 3D sprites
const TEX := 32               ## placeholder tile resolution (32x32)

## Texture filter used by every 3D material / sprite (crisp pixels, mipmaps reduce shimmer at distance).
const FILTER := BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
