use std::{env, fs, path::PathBuf};

fn main() {
    // Generate a tiny valid Windows ICO so a clean checkout can build without
    // relying on an untracked binary asset.
    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").expect("CARGO_MANIFEST_DIR"));
    let icons = manifest_dir.join("icons");
    fs::create_dir_all(&icons).expect("create Tauri icons directory");

    let ico: Vec<u8> = vec![
        0, 0, 1, 0, 1, 0, // ICONDIR: one image
        1, 1, 0, 0, 1, 0, 32, 0, // ICONDIRENTRY: 1x1, 32-bit
        48, 0, 0, 0, 22, 0, 0, 0, // image size and offset
        40, 0, 0, 0, // BITMAPINFOHEADER size
        1, 0, 0, 0, // width
        2, 0, 0, 0, // height includes XOR and AND masks
        1, 0, 32, 0, // planes, bits per pixel
        0, 0, 0, 0, // BI_RGB
        4, 0, 0, 0, // image data size
        0, 0, 0, 0, // horizontal resolution
        0, 0, 0, 0, // vertical resolution
        0, 0, 0, 0, // colors used
        0, 0, 0, 0, // important colors
        35, 190, 235, 255, // BGRA pixel: cyan-blue
        0, 0, 0, 0, // AND mask
    ];
    fs::write(icons.join("icon.ico"), &ico).expect("write generated Windows icon");
    tauri_build::build()
}
