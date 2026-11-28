# SCons options for the custom Godot web export template (smaller than the official one).
# Cloudflare Pages accepts files up to 25 MiB; the official index.wasm is ~38 MB.
# Build: tools/build-web-template.sh
platform = "web"
target = "template_release"
threads = "no"
optimize = "size_extra"
lto = "full"
disable_3d = "yes"

# Modules this game does not use (no 3D, no audio files, no networking, no XR, no video,
# no texture encoders at runtime). Kept: gdscript, freetype, text_server_fb, svg, webp, jpg,
# godot_physics_2d, mbedtls, bcdec.
for _m in [
    "astcenc", "basis_universal", "betsy", "bmp", "camera", "csg", "cvtt", "dds", "enet", "etcpak",
    "fbx", "glslang", "gltf", "godot_physics_3d", "gridmap", "hdr", "interactive_music",
    "jolt_physics", "jsonrpc", "ktx", "lightmapper_rd", "meshoptimizer", "mobile_vr", "mono",
    "mp3", "msdfgen", "multiplayer", "navigation_2d", "navigation_3d", "noise",
    "objectdb_profiler", "ogg", "openxr", "raycast", "regex", "text_server_adv", "tga",
    "theora", "tinyexr", "upnp", "vhacd", "visual_shader", "vorbis", "webrtc", "websocket",
    "webxr", "xatlas_unwrap", "zip",
]:
    globals()["module_%s_enabled" % _m] = "no"
