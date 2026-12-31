//! Cosmic PBR Equirectangular Texture Pack (Solar System Scope / NASA, CC BY 4.0)
//! Loads 11 GPU textures with gamma-correct box-filtered mipmaps into a single shared `@group(1)`
//! bind group used across all 33 WGSL scenes for Universe-Sandbox-caliber photorealism.

use std::path::{Path, PathBuf};
use std::time::Instant;

pub struct CosmicTextures {
    pub bgl: wgpu::BindGroupLayout,
    pub bg: wgpu::BindGroup,
    pub loaded_count: usize,
    pub total_mb: f32,
}

fn find_tex_path(rel: &str) -> Option<PathBuf> {
    let mut candidates = Vec::new();
    if let Ok(mut exe) = std::env::current_exe() {
        exe.pop();
        candidates.push(exe.join("assets").join("textures").join(rel));
        if let Some(p1) = exe.parent() {
            if let Some(p2) = p1.parent() {
                candidates.push(p2.join("assets").join("textures").join(rel));
            }
        }
    }
    candidates.push(
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("assets")
            .join("textures")
            .join(rel),
    );
    candidates.into_iter().find(|p| p.exists())
}

fn srgb_to_lin_lut() -> [f32; 256] {
    let mut lut = [0.0f32; 256];
    for i in 0..256 {
        let s = i as f32 / 255.0;
        lut[i] = if s <= 0.04045 {
            s / 12.92
        } else {
            ((s + 0.055) / 1.055).powf(2.4)
        };
    }
    lut
}

fn lin_to_srgb_byte(l: f32) -> u8 {
    let c = l.clamp(0.0, 1.0);
    let s = if c <= 0.0031308 {
        c * 12.92
    } else {
        1.055 * c.powf(1.0 / 2.4) - 0.055
    };
    (s * 255.0 + 0.5).clamp(0.0, 255.0) as u8
}

fn downsample_2x(src: &[u8], w: u32, h: u32, srgb: bool, lut: &[f32; 256]) -> (Vec<u8>, u32, u32) {
    let nw = (w / 2).max(1);
    let nh = (h / 2).max(1);
    let mut dst = vec![0u8; (nw * nh * 4) as usize];
    for y in 0..nh {
        let y0 = (y * 2).min(h - 1);
        let y1 = (y * 2 + 1).min(h - 1);
        for x in 0..nw {
            let x0 = (x * 2).min(w - 1);
            let x1 = (x * 2 + 1).min(w - 1);
            let idx = [
                ((y0 * w + x0) * 4) as usize,
                ((y0 * w + x1) * 4) as usize,
                ((y1 * w + x0) * 4) as usize,
                ((y1 * w + x1) * 4) as usize,
            ];
            let out_i = ((y * nw + x) * 4) as usize;
            if srgb {
                for c in 0..3 {
                    let avg = 0.25
                        * (lut[src[idx[0] + c] as usize]
                            + lut[src[idx[1] + c] as usize]
                            + lut[src[idx[2] + c] as usize]
                            + lut[src[idx[3] + c] as usize]);
                    dst[out_i + c] = lin_to_srgb_byte(avg);
                }
            } else {
                for c in 0..3 {
                    let sum = src[idx[0] + c] as u32
                        + src[idx[1] + c] as u32
                        + src[idx[2] + c] as u32
                        + src[idx[3] + c] as u32;
                    dst[out_i + c] = (sum / 4) as u8;
                }
            }
            let a_sum = src[idx[0] + 3] as u32
                + src[idx[1] + 3] as u32
                + src[idx[2] + 3] as u32
                + src[idx[3] + 3] as u32;
            dst[out_i + 3] = (a_sum / 4) as u8;
        }
    }
    (dst, nw, nh)
}

fn upload_rgba_mipmapped(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    label: &str,
    mut data: Vec<u8>,
    mut w: u32,
    mut h: u32,
    srgb: bool,
    max_dim: u32,
    lut: &[f32; 256],
) -> (wgpu::Texture, wgpu::TextureView, usize) {
    // Fast power-of-2 cap downsampling before GPU upload if larger than GPU budget
    while w > max_dim || h > max_dim {
        let (nd, nw, nh) = downsample_2x(&data, w, h, srgb, lut);
        data = nd;
        w = nw;
        h = nh;
    }

    let mips = ((w.max(h) as f32).log2().floor() as u32 + 1).clamp(1, 13);
    let format = if srgb {
        wgpu::TextureFormat::Rgba8UnormSrgb
    } else {
        wgpu::TextureFormat::Rgba8Unorm
    };
    let tex = device.create_texture(&wgpu::TextureDescriptor {
        label: Some(label),
        size: wgpu::Extent3d {
            width: w,
            height: h,
            depth_or_array_layers: 1,
        },
        mip_level_count: mips,
        sample_count: 1,
        dimension: wgpu::TextureDimension::D2,
        format,
        usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
        view_formats: &[],
    });

    let mut cur_w = w;
    let mut cur_h = h;
    let mut cur_data = data;
    let mut bytes_uploaded = 0usize;

    for mip in 0..mips {
        queue.write_texture(
            wgpu::TexelCopyTextureInfo {
                texture: &tex,
                mip_level: mip,
                origin: wgpu::Origin3d::ZERO,
                aspect: wgpu::TextureAspect::All,
            },
            &cur_data,
            wgpu::TexelCopyBufferLayout {
                offset: 0,
                bytes_per_row: Some(4 * cur_w),
                rows_per_image: Some(cur_h),
            },
            wgpu::Extent3d {
                width: cur_w,
                height: cur_h,
                depth_or_array_layers: 1,
            },
        );
        bytes_uploaded += cur_data.len();
        if mip + 1 < mips {
            let (nd, nw, nh) = downsample_2x(&cur_data, cur_w, cur_h, srgb, lut);
            cur_data = nd;
            cur_w = nw;
            cur_h = nh;
        }
    }

    let view = tex.create_view(&wgpu::TextureViewDescriptor::default());
    (tex, view, bytes_uploaded)
}

fn load_rgba_file(path: &Path) -> Result<(Vec<u8>, u32, u32), String> {
    let img = image::open(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let rgba = img.to_rgba8();
    let (w, h) = rgba.dimensions();
    Ok((rgba.into_raw(), w, h))
}

fn make_bgl_entry(binding: u32) -> wgpu::BindGroupLayoutEntry {
    wgpu::BindGroupLayoutEntry {
        binding,
        visibility: wgpu::ShaderStages::FRAGMENT,
        ty: wgpu::BindingType::Texture {
            sample_type: wgpu::TextureSampleType::Float { filterable: true },
            view_dimension: wgpu::TextureViewDimension::D2,
            multisampled: false,
        },
        count: None,
    }
}

impl CosmicTextures {
    pub fn load(device: &wgpu::Device, queue: &wgpu::Queue, is_mobile_gpu: bool, is_software: bool) -> Self {
        let t0 = Instant::now();
        let lut = srgb_to_lin_lut();
        let hw_max = device.limits().max_texture_dimension_2d.max(512);
        let max_dim = if is_software {
            1024.min(hw_max)
        } else if is_mobile_gpu {
            4096.min(hw_max)
        } else {
            8192.min(hw_max)
        };

        let mut loaded_count = 0usize;
        let mut total_bytes = 0usize;

        let mut load_tex = |label: &str, rel: &str, srgb: bool, fallback: [u8; 4], cap: u32| -> (wgpu::Texture, wgpu::TextureView) {
            let use_cap = max_dim.min(cap);
            if let Some(p) = find_tex_path(rel) {
                match load_rgba_file(&p) {
                    Ok((data, w, h)) => {
                        let (tex, view, bytes) = upload_rgba_mipmapped(device, queue, label, data, w, h, srgb, use_cap, &lut);
                        loaded_count += 1;
                        total_bytes += bytes;
                        return (tex, view);
                    }
                    Err(e) => {
                        eprintln!("[TEX WARN] failed to load {rel}: {e}");
                    }
                }
            }
            let (tex, view, _) = upload_rgba_mipmapped(device, queue, label, fallback.to_vec(), 1, 1, srgb, 1, &lut);
            (tex, view)
        };

        let (_, v_mw) = load_tex("t_milkyway", "milkyway.jpg", true, [2, 3, 7, 255], max_dim);
        let (_, v_ed) = load_tex("t_earth_day", "earth_day.jpg", true, [18, 62, 132, 255], max_dim);
        let (_, v_ec) = load_tex("t_earth_clouds", "earth_clouds.jpg", false, [0, 0, 0, 255], max_dim);
        let (_, v_en) = load_tex("t_earth_night", "earth_night.jpg", true, [0, 0, 0, 255], max_dim.min(4096));
        let (_, v_sun) = load_tex("t_sun", "sun.jpg", true, [255, 168, 42, 255], max_dim);
        let (_, v_jup) = load_tex("t_jupiter", "jupiter.jpg", true, [196, 152, 112, 255], max_dim);
        let (_, v_sat) = load_tex("t_saturn", "saturn.jpg", true, [212, 188, 138, 255], max_dim);
        let (_, v_sring) = load_tex("t_saturn_ring", "saturn_ring.png", true, [200, 180, 150, 180], max_dim);
        let (_, v_moon) = load_tex("t_moon", "moon.jpg", true, [168, 168, 172, 255], max_dim);
        let (_, v_mars) = load_tex("t_mars", "mars.jpg", true, [186, 98, 62, 255], max_dim);
        drop(load_tex);

        // Pack Mercury, Venus, Uranus, Neptune into one 2x2 sRGB atlas respecting hardware max_texture_dimension_2d
        let qw = if is_software { 512u32 } else { 2048u32.min(hw_max / 2) }.max(256);
        let qh = qw / 2;
        let aw = qw * 2;
        let ah = qh * 2;
        let mut atlas = vec![20u8; (aw * ah * 4) as usize];
        let quads: [(&str, u32, u32); 4] = [
            ("mercury.jpg", 0, 0),
            ("venus.jpg", 1, 0),
            ("uranus.jpg", 0, 1),
            ("neptune.jpg", 1, 1),
        ];
        let mut outer_ok = 0usize;
        for (fname, qx, qy) in quads {
            if let Some(p) = find_tex_path(fname) {
                if let Ok(img) = image::open(&p) {
                    let resized = img.resize_exact(qw, qh, image::imageops::FilterType::Triangle).to_rgba8();
                    let raw = resized.as_raw();
                    for y in 0..qh {
                        let dst_off = (((qy * qh + y) * aw + qx * qw) * 4) as usize;
                        let src_off = ((y * qw) * 4) as usize;
                        atlas[dst_off..dst_off + (qw * 4) as usize]
                            .copy_from_slice(&raw[src_off..src_off + (qw * 4) as usize]);
                    }
                    outer_ok += 1;
                }
            }
        }
        let (_, v_outer, outer_bytes) = upload_rgba_mipmapped(device, queue, "t_outer_planets", atlas, aw, ah, true, max_dim.min(4096), &lut);
        if outer_ok > 0 {
            loaded_count += 1;
            total_bytes += outer_bytes;
        }

        // Pack earth_normal (RG) + earth_spec (B=ocean mask) into one fast linear RGBA texture!
        let (_, v_ens) = match (find_tex_path("earth_normal.jpg"), find_tex_path("earth_spec.jpg")) {
            (Some(pn), Some(ps)) => match (load_rgba_file(&pn), load_rgba_file(&ps)) {
                (Ok((mut dn, wn, hn)), Ok((ds, ws, hs))) if wn == ws && hn == hs => {
                    for i in 0..(wn * hn) as usize {
                        dn[i * 4 + 2] = ds[i * 4]; // B = ocean specular (white=ocean, black=land)
                        dn[i * 4 + 3] = 255;
                    }
                    let (t, v, bytes) = upload_rgba_mipmapped(device, queue, "t_earth_norm_spec", dn, wn, hn, false, 2048, &lut);
                    loaded_count += 1;
                    total_bytes += bytes;
                    (t, v)
                }
                _ => {
                    let (t, v, _) = upload_rgba_mipmapped(device, queue, "t_earth_norm_spec", vec![128, 128, 255, 255], 1, 1, false, 1, &lut);
                    (t, v)
                }
            },
            _ => {
                let (t, v, _) = upload_rgba_mipmapped(device, queue, "t_earth_norm_spec", vec![128, 128, 255, 255], 1, 1, false, 1, &lut);
                (t, v)
            }
        };

        let bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("cosmic_tex_bgl"),
            entries: &[
                wgpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                    count: None,
                },
                make_bgl_entry(1),
                make_bgl_entry(2),
                make_bgl_entry(3),
                make_bgl_entry(4),
                make_bgl_entry(5),
                make_bgl_entry(6),
                make_bgl_entry(7),
                make_bgl_entry(8),
                make_bgl_entry(9),
                make_bgl_entry(10),
                make_bgl_entry(11),
                make_bgl_entry(12),
            ],
        });

        let sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            label: Some("cosmic_tex_sampler"),
            address_mode_u: wgpu::AddressMode::Repeat,
            address_mode_v: wgpu::AddressMode::ClampToEdge,
            address_mode_w: wgpu::AddressMode::ClampToEdge,
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            mipmap_filter: wgpu::MipmapFilterMode::Linear,
            anisotropy_clamp: 16,
            ..Default::default()
        });

        let bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("cosmic_tex_bg"),
            layout: &bgl,
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: wgpu::BindingResource::Sampler(&sampler) },
                wgpu::BindGroupEntry { binding: 1, resource: wgpu::BindingResource::TextureView(&v_mw) },
                wgpu::BindGroupEntry { binding: 2, resource: wgpu::BindingResource::TextureView(&v_ed) },
                wgpu::BindGroupEntry { binding: 3, resource: wgpu::BindingResource::TextureView(&v_ec) },
                wgpu::BindGroupEntry { binding: 4, resource: wgpu::BindingResource::TextureView(&v_en) },
                wgpu::BindGroupEntry { binding: 5, resource: wgpu::BindingResource::TextureView(&v_ens) },
                wgpu::BindGroupEntry { binding: 6, resource: wgpu::BindingResource::TextureView(&v_sun) },
                wgpu::BindGroupEntry { binding: 7, resource: wgpu::BindingResource::TextureView(&v_jup) },
                wgpu::BindGroupEntry { binding: 8, resource: wgpu::BindingResource::TextureView(&v_sat) },
                wgpu::BindGroupEntry { binding: 9, resource: wgpu::BindingResource::TextureView(&v_sring) },
                wgpu::BindGroupEntry { binding: 10, resource: wgpu::BindingResource::TextureView(&v_moon) },
                wgpu::BindGroupEntry { binding: 11, resource: wgpu::BindingResource::TextureView(&v_mars) },
                wgpu::BindGroupEntry { binding: 12, resource: wgpu::BindingResource::TextureView(&v_outer) },
            ],
        });

        let total_mb = total_bytes as f32 / (1024.0 * 1024.0);
        println!(
            "  LOADED COSMIC TEXTURES: {loaded_count}/12 maps (+4 outer planets packed) | cap={max_dim}px | {total_mb:.1} MB VRAM (mipmapped) in {}ms",
            t0.elapsed().as_millis()
        );

        Self { bgl, bg, loaded_count, total_mb }
    }
}
