<?php
$pageTitle  = 'Customer App Banners & Ads';
$activePage = 'app_settings';
require __DIR__ . '/../components/layout_start.php';
?>

<!-- 1. Home Dashboard Top Ad Banner (Multi-Slide Auto Carousel) -->
<div class="grid-2" style="margin-bottom:22px;">
    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header">
            <h3 class="card-title">Home Dashboard Top Ad Banner</h3>
            <span class="card-chip">Dashboard Size: 1080 × 450 px (12:5)</span>
        </div>
        <form id="dashboardAdForm">
            <input type="hidden" name="section" value="dashboard_ad">
            <div class="form-row">
                <div class="form-group">
                    <label>Display Mode</label>
                    <select id="adModeInput" name="display_mode" onchange="renderAdPreview()">
                        <option value="image_only">Full Ad Image Only</option>
                        <option value="overlay">Ad Image + Text &amp; Button</option>
                    </select>
                </div>
                <div class="form-group">
                    <label>CTA Button Text</label>
                    <input type="text" id="adCtaInput" name="cta_text" maxlength="40"
                           placeholder="Unlock Deal" oninput="renderAdPreview()">
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label>Ad Headline (for Overlay Mode)</label>
                    <input type="text" id="adTitleInput" name="title" maxlength="100"
                           placeholder="Your Exclusive 2026 Deal Is Here!" oninput="renderAdPreview()">
                </div>
                <div class="form-group">
                    <label>Ad Subtitle (for Overlay Mode)</label>
                    <input type="text" id="adSubtitleInput" name="subtitle" maxlength="120"
                           placeholder="Claim your benefits now" oninput="renderAdPreview()">
                </div>
            </div>

            <div class="form-group">
                <label>Add Ad Image by URL</label>
                <div style="display:flex;gap:8px;">
                    <input type="text" id="adAddUrlInput" placeholder="https://...">
                    <button type="button" class="btn btn-secondary btn-sm" onclick="addAdUrl()">+ Add URL</button>
                </div>
            </div>

            <div class="form-group">
                <label>Upload One or More Ad Images (JPG, PNG, WEBP — Recommended: 1080 × 450 px)</label>
                <input type="file" id="adImageFilesInput" name="image_files[]" multiple
                       accept="image/jpeg,image/png,image/webp"
                       onchange="handleAdFilesSelected(this)">
            </div>

            <div style="padding:10px 12px;border-radius:10px;background:rgba(12,130,142,0.08);border:1px solid rgba(12,130,142,0.18);font-size:12.5px;margin-bottom:12px;">
                <strong>Dashboard Size:</strong> 1080 × 450 px (12:5 ratio) &nbsp;|&nbsp;
                <strong>Slides:</strong> <span id="adSlideCount">0</span> (2+ images auto-slide every 4s in app)
            </div>

            <div id="adSlideList" style="display:grid;gap:8px;margin-bottom:14px;"></div>

            <div style="display:flex;gap:10px;flex-wrap:wrap;">
                <button type="submit" class="btn btn-primary">Save Dashboard Ads</button>
                <button type="button" class="btn btn-secondary" onclick="resetDashboardAd()">Reset to Default</button>
            </div>
        </form>
    </div>

    <div class="card anim-fade-up anim-delay-2">
        <div class="card-header">
            <h3 class="card-title">Dashboard Top Preview</h3>
            <span class="card-chip" id="adPreviewChip">12:5 Ratio</span>
        </div>
        <div style="max-width:360px;margin:0 auto;border-radius:20px;overflow:hidden;background:#0F172A;color:#FFFFFF;border:1px solid rgba(148,163,184,0.25);">
            <div style="display:flex;align-items:center;justify-content:space-between;padding:12px 16px;">
                <div style="font-weight:800;font-size:16px;">DiaCare</div>
                <div style="font-size:12px;color:#94A3B8;">🔄 &nbsp; 🔔</div>
            </div>
            <div style="padding:0;position:relative;">
                <div id="adPreviewBox"
                     style="position:relative;width:100%;aspect-ratio:12/5;overflow:hidden;background:linear-gradient(135deg,#1E293B,#0F172A);display:flex;align-items:center;justify-content:center;">
                    <span style="color:#94A3B8;font-size:12px;">Default 2026 Deal Banner</span>
                </div>
                <div id="adPreviewDots" style="position:absolute;left:0;right:0;bottom:8px;display:flex;justify-content:center;gap:5px;pointer-events:none;"></div>
            </div>
        </div>
    </div>
</div>

<!-- 2. Customer Login Screen Banner -->
<div class="grid-2">
    <div class="card anim-fade-up anim-delay-2">
        <div class="card-header">
            <h3 class="card-title">Customer Login Screen Banner</h3>
            <span class="card-chip">Login Size: 1080 × 680 px (16:10)</span>
        </div>
        <form id="loginBannerForm">
            <input type="hidden" name="section" value="login_banner">
            <div class="form-group">
                <label>Headline Text</label>
                <input type="text" id="bannerTitleInput" name="title" maxlength="120" required
                       placeholder="Diabetes Care Backed by Science"
                       oninput="updateBannerPreview()">
            </div>
            <div class="form-group">
                <label>Banner Image URL (optional)</label>
                <input type="text" id="bannerImageUrlInput" name="image_url"
                       placeholder="https://... or upload an image below"
                       oninput="previewBannerUrl(this.value)">
            </div>
            <div class="form-group">
                <label>Upload Banner Image (JPG, PNG, WEBP — Recommended: 1080 × 680 px)</label>
                <input type="file" id="bannerImageFileInput" name="image_file"
                       accept="image/jpeg,image/png,image/webp"
                       onchange="previewBannerFile(this)">
            </div>
            <div style="padding:10px 12px;border-radius:10px;background:rgba(12,130,142,0.08);border:1px solid rgba(12,130,142,0.18);font-size:12.5px;margin-bottom:14px;">
                <strong>Login Banner Size:</strong> 1080 × 680 px (16:10) &nbsp;|&nbsp;
                <strong>Photo Size:</strong> <span id="loginMeasuredText">Not measured</span>
            </div>
            <div style="display:flex;gap:10px;flex-wrap:wrap;">
                <button type="submit" class="btn btn-primary">Save Login Banner</button>
                <button type="button" class="btn btn-secondary" onclick="resetBanner()">Reset to Default</button>
            </div>
        </form>
    </div>

    <div class="card anim-fade-up anim-delay-3">
        <div class="card-header">
            <h3 class="card-title">Login Screen Live Preview</h3>
            <span class="card-chip">16:10 Ratio</span>
        </div>
        <div style="max-width:340px;margin:0 auto;padding:18px;border:1px solid rgba(148,163,184,0.25);border-radius:22px;background:#FFFFFF;color:#0F172A;text-align:center;">
            <div style="font-weight:800;font-size:18px;margin-bottom:12px;">DiaCare<span style="color:#0C828E;">.</span></div>
            <div id="bannerPreviewBox"
                 style="width:100%;aspect-ratio:16/10;border-radius:18px;overflow:hidden;background:linear-gradient(135deg,#E6F7F8,#F0FDF4,#E0F2FE);display:flex;align-items:center;justify-content:center;margin-bottom:14px;">
                <span style="color:#64748B;font-size:13px;">Default Static Banner</span>
            </div>
            <div id="bannerPreviewTitle" style="font-size:17px;font-weight:800;line-height:1.25;color:#0F172A;">
                Diabetes Care Backed by Science
            </div>
        </div>
    </div>
</div>

<script>
// Saved server slides: [{ url, width, height, file_size_kb }]
let savedAdSlides = [];
// Pending local file previews: [{ name, dataUrl, width, height, kb }]
let pendingAdFiles = [];
let previewSlideIdx = 0;
let previewTimer = null;

function formatMeasureText(width, height, kb = null) {
    if (!width || !height) return 'Measuring...';
    const ratio = (width / height).toFixed(2);
    const sizePart = kb !== null ? ` • ${kb} KB` : '';
    return `${width} × ${height} px (ratio ${ratio})${sizePart}`;
}

function measureImageSrc(src, cb) {
    if (!src) return;
    const probe = new Image();
    probe.onload = () => cb(probe.naturalWidth, probe.naturalHeight);
    probe.src = src;
}

function getAllPreviewSlides() {
    return [
        ...savedAdSlides.map(s => ({ src: s.url, label: s.url.split('/').pop(), width: s.width, height: s.height, kb: s.file_size_kb, saved: true })),
        ...pendingAdFiles.map(f => ({ src: f.dataUrl, label: f.name + ' (unsaved)', width: f.width, height: f.height, kb: f.kb, saved: false })),
    ];
}

function renderAdSlideList() {
    const listEl = document.getElementById('adSlideList');
    const slides = getAllPreviewSlides();
    document.getElementById('adSlideCount').textContent = slides.length;

    if (!slides.length) {
        listEl.innerHTML = '<div style="font-size:12.5px;color:#64748B;">No custom ad images added yet (showing default 2026 deal banner).</div>';
        return;
    }

    listEl.innerHTML = slides.map((s, idx) => `
        <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;padding:8px 10px;border:1px solid rgba(148,163,184,0.25);border-radius:10px;">
            <div style="display:flex;align-items:center;gap:10px;min-width:0;">
                <img src="${AdminUI.esc(s.src)}" alt="" style="width:64px;height:28px;border-radius:6px;object-fit:cover;flex-shrink:0;">
                <div style="min-width:0;">
                    <div style="font-size:12.5px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">Slide ${idx + 1}: ${AdminUI.esc(s.label)}</div>
                    <div id="slideMeasure_${idx}" style="font-size:11.5px;color:#64748B;">${formatMeasureText(s.width, s.height, s.kb)}</div>
                </div>
            </div>
            ${s.saved
                ? `<button type="button" class="btn btn-sm btn-danger" onclick="removeSavedAdSlide(${idx})">Remove</button>`
                : `<span style="font-size:11px;color:#0C828E;font-weight:600;">Ready</span>`}
        </div>
    `).join('');

    slides.forEach((s, idx) => {
        if (!s.width || !s.height) {
            measureImageSrc(s.src, (w, h) => {
                const el = document.getElementById(`slideMeasure_${idx}`);
                if (el) el.textContent = formatMeasureText(w, h, s.kb);
            });
        }
    });
}

function removeSavedAdSlide(idx) {
    savedAdSlides.splice(idx, 1);
    previewSlideIdx = 0;
    renderAdSlideList();
    renderAdPreview();
}

function addAdUrl() {
    const input = document.getElementById('adAddUrlInput');
    const url = input.value.trim();
    if (!url) return;
    if (!/^https?:\/\//i.test(url) && !url.startsWith('/')) {
        AdminUI.toast('Please enter a valid http(s):// image URL.', true);
        return;
    }
    savedAdSlides.push({ url, width: null, height: null, file_size_kb: null });
    input.value = '';
    renderAdSlideList();
    renderAdPreview();
}

function handleAdFilesSelected(input) {
    pendingAdFiles = [];
    const files = Array.from(input.files || []);
    if (!files.length) {
        renderAdSlideList();
        renderAdPreview();
        return;
    }
    let loaded = 0;
    files.forEach((file) => {
        const kb = Math.round(file.size / 1024);
        const reader = new FileReader();
        reader.onload = (e) => {
            const dataUrl = e.target.result;
            measureImageSrc(dataUrl, (w, h) => {
                pendingAdFiles.push({ name: file.name, dataUrl, width: w, height: h, kb });
                loaded++;
                if (loaded === files.length) {
                    renderAdSlideList();
                    renderAdPreview();
                }
            });
        };
        reader.readAsDataURL(file);
    });
}

function renderAdPreview() {
    const box = document.getElementById('adPreviewBox');
    const dotsEl = document.getElementById('adPreviewDots');
    const chipEl = document.getElementById('adPreviewChip');
    const mode = document.getElementById('adModeInput').value;
    const title = document.getElementById('adTitleInput').value.trim() || 'Your Exclusive 2026 Deal Is Here!';
    const subtitle = document.getElementById('adSubtitleInput').value.trim() || 'Claim your benefits now';
    const cta = document.getElementById('adCtaInput').value.trim() || 'Unlock Deal';

    const slides = getAllPreviewSlides();
    if (previewTimer) {
        clearInterval(previewTimer);
        previewTimer = null;
    }

    if (!slides.length) {
        chipEl.textContent = '12:5 Ratio';
        dotsEl.innerHTML = '';
        box.innerHTML = `<div style="padding:14px;text-align:left;width:100%;">
            <div style="font-weight:800;font-size:15px;">${AdminUI.esc(title)}</div>
            <div style="font-size:11.5px;color:#CBD5E1;margin:4px 0 10px;">${AdminUI.esc(subtitle)}</div>
            <span style="display:inline-block;background:#FDE047;color:#0F172A;font-weight:700;font-size:11px;padding:4px 12px;border-radius:14px;">${AdminUI.esc(cta)}</span>
        </div>`;
        return;
    }

    if (previewSlideIdx >= slides.length) previewSlideIdx = 0;
    chipEl.textContent = slides.length > 1 ? `Auto Carousel (${slides.length} slides)` : '12:5 Ratio';

    const drawSlide = () => {
        const s = slides[previewSlideIdx] || slides[0];
        const overlayHtml = mode === 'overlay' ? `
            <div style="position:absolute;inset:0;background:linear-gradient(90deg,rgba(15,23,42,0.82) 0%,rgba(15,23,42,0.2) 70%);padding:12px 14px;display:flex;flex-direction:column;justify-content:center;align-items:flex-start;">
                <div style="font-weight:800;font-size:14px;line-height:1.2;">${AdminUI.esc(title)}</div>
                <div style="font-size:11px;color:#E2E8F0;margin:3px 0 8px;">${AdminUI.esc(subtitle)}</div>
                <span style="background:#FDE047;color:#0F172A;font-weight:700;font-size:10.5px;padding:4px 10px;border-radius:12px;">${AdminUI.esc(cta)}</span>
            </div>` : '';
        box.innerHTML = `<img src="${AdminUI.esc(s.src)}" alt="Dashboard Ad" style="width:100%;height:100%;object-fit:cover;">${overlayHtml}`;
        dotsEl.innerHTML = slides.length > 1 ? slides.map((_, i) => `
            <span style="width:${i === previewSlideIdx ? 16 : 6}px;height:5px;border-radius:3px;background:${i === previewSlideIdx ? '#FFFFFF' : 'rgba(255,255,255,0.38)'};transition:all 0.25s;"></span>
        `).join('') : '';
    };

    drawSlide();
    if (slides.length > 1) {
        previewTimer = setInterval(() => {
            previewSlideIdx = (previewSlideIdx + 1) % slides.length;
            drawSlide();
        }, 3000);
    }
}

// ---- Login Banner Helpers ----
function renderBannerPreview(src) {
    const box = document.getElementById('bannerPreviewBox');
    if (src) {
        box.innerHTML = `<img src="${AdminUI.esc(src)}" alt="Login Banner" style="width:100%;height:100%;object-fit:cover;" onerror="this.parentElement.innerHTML='<span style=\\'color:#EF4444;font-size:13px;\\'>Could not load image preview</span>'">`;
    } else {
        box.innerHTML = `<div style="padding:16px;text-align:center;color:#0F766E;font-weight:600;font-size:13px;">Default DiaCare Static Banner<br><small style="color:#64748B;font-weight:400;">Upload an image or paste a URL to customize</small></div>`;
    }
}

function updateBannerPreview() {
    const title = document.getElementById('bannerTitleInput').value.trim() || 'Diabetes Care Backed by Science';
    document.getElementById('bannerPreviewTitle').textContent = title;
}

function previewBannerUrl(val) {
    const fileInput = document.getElementById('bannerImageFileInput');
    if (fileInput && fileInput.files && fileInput.files.length > 0) return;
    const url = (val || '').trim();
    renderBannerPreview(url);
    if (!url) {
        document.getElementById('loginMeasuredText').textContent = 'Default (no custom photo)';
        return;
    }
    measureImageSrc(url, (w, h) => {
        document.getElementById('loginMeasuredText').textContent = formatMeasureText(w, h);
    });
}

function previewBannerFile(input) {
    const file = input.files && input.files[0];
    if (!file) {
        previewBannerUrl(document.getElementById('bannerImageUrlInput').value);
        return;
    }
    const kb = Math.round(file.size / 1024);
    const reader = new FileReader();
    reader.onload = (e) => {
        renderBannerPreview(e.target.result);
        measureImageSrc(e.target.result, (w, h) => {
            document.getElementById('loginMeasuredText').textContent = formatMeasureText(w, h, kb);
        });
    };
    reader.readAsDataURL(file);
}

// ---- Load & Save ----
async function loadBannerSettings() {
    try {
        const data = await AdminUI.api('app_settings.php');
        const ad = data.dashboard_ad || {};
        const lb = data.login_banner || {};

        savedAdSlides = Array.isArray(ad.image_items) ? ad.image_items : [];
        pendingAdFiles = [];
        document.getElementById('adModeInput').value = ad.display_mode || 'image_only';
        document.getElementById('adCtaInput').value = ad.cta_text || 'Unlock Deal';
        document.getElementById('adTitleInput').value = ad.title || 'Your Exclusive 2026 Deal Is Here!';
        document.getElementById('adSubtitleInput').value = ad.subtitle || 'Claim your benefits now';
        document.getElementById('adImageFilesInput').value = '';
        renderAdSlideList();
        renderAdPreview();

        const lbUrl = lb.image_url || '';
        document.getElementById('bannerTitleInput').value = lb.title || 'Diabetes Care Backed by Science';
        document.getElementById('bannerImageUrlInput').value = lbUrl;
        document.getElementById('bannerImageFileInput').value = '';
        renderBannerPreview(lbUrl);
        updateBannerPreview();
        if (lb.width && lb.height) {
            document.getElementById('loginMeasuredText').textContent = formatMeasureText(lb.width, lb.height, lb.file_size_kb);
        } else if (!lbUrl) {
            document.getElementById('loginMeasuredText').textContent = 'Default (no custom photo)';
        } else {
            measureImageSrc(lbUrl, (w, h) => {
                document.getElementById('loginMeasuredText').textContent = formatMeasureText(w, h);
            });
        }
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
}

document.getElementById('dashboardAdForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const formData = new FormData(e.target);
    formData.append('images_json', JSON.stringify(savedAdSlides.map(s => s.url)));
    try {
        await AdminUI.api('app_settings.php', { method: 'POST', body: formData });
        AdminUI.toast('Dashboard ad banner updated.');
        loadBannerSettings();
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
});

document.getElementById('loginBannerForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
        await AdminUI.api('app_settings.php', { method: 'POST', body: new FormData(e.target) });
        AdminUI.toast('Login banner updated.');
        loadBannerSettings();
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
});

function resetDashboardAd() {
    AdminUI.confirmAction(
        'Reset Dashboard Ads',
        'Remove all custom ad images and reset to the default 2026 deal banner?',
        async () => {
            const fd = new FormData();
            fd.append('section', 'dashboard_ad');
            fd.append('images_json', '[]');
            fd.append('display_mode', 'image_only');
            fd.append('title', 'Your Exclusive 2026 Deal Is Here!');
            fd.append('subtitle', 'Claim your benefits now');
            fd.append('cta_text', 'Unlock Deal');
            await AdminUI.api('app_settings.php', { method: 'POST', body: fd });
            AdminUI.toast('Dashboard ads reset to default.');
            loadBannerSettings();
        }
    );
}

function resetBanner() {
    AdminUI.confirmAction(
        'Reset Login Banner',
        'Reset the Customer App login banner to the default image and headline?',
        async () => {
            const fd = new FormData();
            fd.append('section', 'login_banner');
            fd.append('image_url', '');
            fd.append('title', 'Diabetes Care Backed by Science');
            await AdminUI.api('app_settings.php', { method: 'POST', body: fd });
            AdminUI.toast('Login banner reset to default.');
            loadBannerSettings();
        }
    );
}

document.addEventListener('DOMContentLoaded', loadBannerSettings);
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
