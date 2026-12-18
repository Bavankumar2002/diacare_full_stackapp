<?php
$pageTitle  = 'Food Items Management';
$activePage = 'food_items';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="card anim-fade-up">
    <div class="card-header">
        <div>
            <h3 class="card-title">Food Database Items</h3>
        </div>
        <button class="btn btn-primary btn-sm" type="button" onclick="openFoodModal()">+ Add Food Item</button>
    </div>

    <div class="toolbar">
        <input type="text" id="foodSearch" placeholder="Search food name, category, serving size...">
        <select id="foodCategory">
            <option value="all">All Categories</option>
        </select>
        <select id="foodType">
            <option value="all">All Types</option>
            <option value="standard">Standard Catalog</option>
            <option value="custom">Custom Items</option>
        </select>
        <button class="btn btn-primary" type="button" onclick="loadFoodItems(1)">Filter</button>
    </div>

    <div class="table-wrap">
        <table>
            <thead>
                <tr>
                    <th>Food Item</th>
                    <th>Category</th>
                    <th>Serving Size</th>
                    <th>Calories</th>
                    <th>Macros (C / P / F)</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody id="foodTableBody"><tr><td colspan="6">Loading...</td></tr></tbody>
        </table>
    </div>
    <div class="pagination" id="foodPagination"></div>
</div>

<script>
let foodPage = 1;
let knownCategories = [
    'Breakfast', 'Lunch/Dinner', 'Breads & Roti', 'Rice & Biryani',
    'Dal & Pulses', 'Curries & Sabzi', 'Non-Veg', 'Snacks',
    'Fruits & Salads', 'Beverages', 'Sweets'
];

function renderCategoryOptions(categories) {
    const sel = document.getElementById('foodCategory');
    const prev = sel.value;
    const merged = Array.from(new Set([...knownCategories, ...(categories || [])])).sort();
    knownCategories = merged;
    sel.innerHTML = `<option value="all">All Categories</option>` +
        (categories || []).map(c => `<option value="${AdminUI.esc(c)}">${AdminUI.esc(c)}</option>`).join('');
    if ([...sel.options].some(o => o.value === prev)) {
        sel.value = prev;
    }
}

async function loadFoodItems(page = 1) {
    foodPage = page;
    const q   = encodeURIComponent(document.getElementById('foodSearch').value.trim());
    const cat = encodeURIComponent(document.getElementById('foodCategory').value);
    const typ = encodeURIComponent(document.getElementById('foodType').value);

    try {
        const data = await AdminUI.api(`food_items.php?q=${q}&category=${cat}&type=${typ}&page=${page}`);
        renderCategoryOptions(data.categories);

        document.getElementById('foodTableBody').innerHTML = data.items.length ? data.items.map(item => {
            const isCustom = Number(item.is_custom) === 1;
            const thumb = item.image_url
                ? `<img src="${AdminUI.esc(item.image_url)}" alt="" style="width:36px;height:36px;border-radius:8px;object-fit:cover;flex-shrink:0;border:1px solid rgba(148,163,184,0.25);">`
                : `<div style="width:36px;height:36px;border-radius:8px;background:rgba(12,130,142,0.12);display:flex;align-items:center;justify-content:center;flex-shrink:0;font-size:16px;">🥗</div>`;

            return `
                <tr>
                    <td>
                        <div style="display:flex;align-items:center;gap:10px;">
                            ${thumb}
                            <div>
                                <strong>${AdminUI.esc(item.name)}</strong><br>
                                <small style="color:#64748B;">#${item.id} • ${isCustom ? 'Custom' : 'Standard'}</small>
                            </div>
                        </div>
                    </td>
                    <td>${AdminUI.esc(item.category)}</td>
                    <td>${AdminUI.esc(item.serving_size)}</td>
                    <td><strong>${Number(item.calories)} kcal</strong></td>
                    <td>
                        <small>
                            C: <strong>${Number(item.carbs_g)}g</strong> •
                            P: <strong>${Number(item.protein_g)}g</strong> •
                            F: <strong>${Number(item.fat_g)}g</strong>
                        </small>
                    </td>
                    <td>
                        <div class="table-actions">
                            <button class="btn btn-sm btn-primary" type="button" onclick="openFoodModal(${item.id})">Edit</button>
                            <button class="btn btn-sm btn-danger" type="button" onclick="deleteFoodItem(${item.id}, ${JSON.stringify(item.name)})">Delete</button>
                        </div>
                    </td>
                </tr>`;
        }).join('') : '<tr><td colspan="6">No food items found.</td></tr>';

        document.getElementById('foodPagination').innerHTML = `
            <span style="color:#64748B;font-size:13px;">Page ${data.page} of ${data.total_pages} (${data.total} total)</span>
            <button class="btn btn-sm btn-secondary" ${data.page <= 1 ? 'disabled' : ''} onclick="loadFoodItems(${data.page - 1})">Prev</button>
            <button class="btn btn-sm btn-secondary" ${data.page >= data.total_pages ? 'disabled' : ''} onclick="loadFoodItems(${data.page + 1})">Next</button>
        `;
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
}

async function openFoodModal(id = null) {
    let item = {
        name: '',
        category: 'Breakfast',
        serving_size: '',
        calories: '',
        carbs_g: '',
        protein_g: '',
        fat_g: '',
        image_url: '',
        is_custom: 0,
    };

    if (id) {
        try {
            item = await AdminUI.api(`food_items.php?id=${id}`);
        } catch (err) {
            AdminUI.toast(err.message, true);
            return;
        }
    }

    const catDatalist = knownCategories.map(c => `<option value="${AdminUI.esc(c)}">`).join('');

    AdminUI.openModal(id ? `Edit Food Item: ${item.name}` : 'Add Food Item', `
        <form id="foodItemForm">
            <div class="form-row">
                <div class="form-group">
                    <label>Food Name</label>
                    <input type="text" name="name" value="${AdminUI.esc(item.name || '')}" maxlength="120" required placeholder="e.g., Steamed Plain Idli">
                </div>
                <div class="form-group">
                    <label>Category</label>
                    <input type="text" name="category" list="foodCategoryList" value="${AdminUI.esc(item.category || '')}" maxlength="50" required placeholder="e.g., Breakfast">
                    <datalist id="foodCategoryList">${catDatalist}</datalist>
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label>Serving Size</label>
                    <input type="text" name="serving_size" value="${AdminUI.esc(item.serving_size || '')}" maxlength="80" required placeholder="e.g., 2 pieces (100g)">
                </div>
                <div class="form-group">
                    <label>Calories (kcal)</label>
                    <input type="number" name="calories" min="0" max="10000" step="1" value="${AdminUI.esc(item.calories ?? '')}" required placeholder="e.g., 130">
                </div>
            </div>
            <div class="form-row" style="grid-template-columns:repeat(3,1fr);">
                <div class="form-group">
                    <label>Carbs (g)</label>
                    <input type="number" name="carbs_g" min="0" max="1000" step="0.1" value="${AdminUI.esc(item.carbs_g ?? '')}" required placeholder="26.0">
                </div>
                <div class="form-group">
                    <label>Protein (g)</label>
                    <input type="number" name="protein_g" min="0" max="1000" step="0.1" value="${AdminUI.esc(item.protein_g ?? '')}" required placeholder="4.0">
                </div>
                <div class="form-group">
                    <label>Fat (g)</label>
                    <input type="number" name="fat_g" min="0" max="1000" step="0.1" value="${AdminUI.esc(item.fat_g ?? '')}" required placeholder="0.4">
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label>Image URL (optional)</label>
                    <input type="text" id="foodImageUrlInput" name="image_url" value="${AdminUI.esc(item.image_url || '')}" placeholder="https://... or upload below" oninput="previewFoodImageUrl(this.value)">
                </div>
                <div class="form-group">
                    <label>Upload Image (JPG, PNG, WEBP)</label>
                    <input type="file" id="foodImageFileInput" name="image_file" accept="image/jpeg,image/png,image/webp" onchange="previewFoodImageFile(this)">
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label>Catalog Type</label>
                    <select name="is_custom">
                        <option value="0" ${Number(item.is_custom) === 0 ? 'selected' : ''}>Standard Catalog</option>
                        <option value="1" ${Number(item.is_custom) === 1 ? 'selected' : ''}>Custom Item</option>
                    </select>
                </div>
                <div class="form-group">
                    <label>Image Preview</label>
                    <div id="foodImagePreviewWrap" style="height:44px;display:flex;align-items:center;gap:10px;">
                        ${item.image_url
                            ? `<img id="foodImagePreview" src="${AdminUI.esc(item.image_url)}" alt="Preview" style="width:44px;height:44px;border-radius:10px;object-fit:cover;border:1px solid rgba(148,163,184,0.3);"><small style="color:#64748B;">Current image</small>`
                            : `<span style="color:#94A3B8;font-size:13px;">No image selected</span>`}
                    </div>
                </div>
            </div>
        </form>
    `, `
        <button class="btn btn-secondary" type="button" onclick="AdminUI.closeModal()">Cancel</button>
        <button class="btn btn-primary" type="button" onclick="saveFoodItem(${id ? id : 'null'})">${id ? 'Save Changes' : 'Add Food Item'}</button>
    `);
}

function previewFoodImageUrl(url) {
    const fileInput = document.getElementById('foodImageFileInput');
    if (fileInput && fileInput.files && fileInput.files.length > 0) return;
    const wrap = document.getElementById('foodImagePreviewWrap');
    if (!wrap) return;
    const trimmed = (url || '').trim();
    wrap.innerHTML = trimmed
        ? `<img src="${AdminUI.esc(trimmed)}" alt="Preview" style="width:44px;height:44px;border-radius:10px;object-fit:cover;border:1px solid rgba(148,163,184,0.3);" onerror="this.style.display='none'"><small style="color:#64748B;">URL preview</small>`
        : `<span style="color:#94A3B8;font-size:13px;">No image selected</span>`;
}

function previewFoodImageFile(input) {
    const wrap = document.getElementById('foodImagePreviewWrap');
    if (!wrap) return;
    const file = input.files && input.files[0];
    if (!file) {
        const urlInput = document.getElementById('foodImageUrlInput');
        previewFoodImageUrl(urlInput ? urlInput.value : '');
        return;
    }
    const reader = new FileReader();
    reader.onload = (e) => {
        wrap.innerHTML = `<img src="${e.target.result}" alt="Preview" style="width:44px;height:44px;border-radius:10px;object-fit:cover;border:1px solid rgba(148,163,184,0.3);"><small style="color:#64748B;">${AdminUI.esc(file.name)}</small>`;
    };
    reader.readAsDataURL(file);
}

async function saveFoodItem(id) {
    const form = document.getElementById('foodItemForm');
    if (!form.reportValidity()) return;

    const formData = new FormData(form);
    if (id) {
        formData.append('id', String(id));
        formData.append('_method', 'PUT');
    }

    try {
        await AdminUI.api('food_items.php', {
            method: 'POST',
            body: formData,
        });
        AdminUI.toast(id ? 'Food item updated.' : 'Food item added.');
        AdminUI.closeModal();
        loadFoodItems(foodPage);
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
}

function deleteFoodItem(id, name) {
    AdminUI.confirmAction(
        'Delete Food Item',
        `Are you sure you want to delete "${name}"?`,
        async () => {
            await AdminUI.api('food_items.php', {
                method: 'DELETE',
                body: JSON.stringify({ id }),
            });
            AdminUI.toast('Food item deleted.');
            loadFoodItems(foodPage);
        },
        true
    );
}

document.getElementById('foodSearch').addEventListener('keydown', (e) => {
    if (e.key === 'Enter') loadFoodItems(1);
});

document.addEventListener('DOMContentLoaded', () => loadFoodItems(1));
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
