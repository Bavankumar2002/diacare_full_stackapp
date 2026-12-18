<?php
$pageTitle  = 'Doctor Management';
$activePage = 'doctors';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="card anim-fade-up">
    <div class="card-header">
        <h3 class="card-title">Registered Doctors &amp; Approvals</h3>
    </div>
    <div class="toolbar">
        <input type="text" id="docSearch" placeholder="Search name, phone, hospital, specialization...">
        <select id="docApproval">
            <option value="all">All Approvals</option>
            <option value="pending">Pending</option>
            <option value="approved">Approved</option>
            <option value="rejected">Rejected</option>
        </select>
        <select id="docActive">
            <option value="all">All Active States</option>
            <option value="active">Active</option>
            <option value="inactive">Inactive</option>
        </select>
        <button class="btn btn-primary" onclick="loadDoctors(1)">Filter</button>
    </div>

    <div class="table-wrap">
        <table>
            <thead>
                <tr>
                    <th>Doctor &amp; Contact</th>
                    <th>Hospital &amp; Specialization</th>
                    <th>Consultation Timings</th>
                    <th>Approval</th>
                    <th>Active</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody id="docTableBody"><tr><td colspan="6">Loading...</td></tr></tbody>
        </table>
    </div>
    <div class="pagination" id="docPagination"></div>
</div>

<script>
let docPage = 1;

async function loadDoctors(page = 1) {
    docPage = page;
    const q = encodeURIComponent(document.getElementById('docSearch').value.trim());
    const app = encodeURIComponent(document.getElementById('docApproval').value);
    const act = encodeURIComponent(document.getElementById('docActive').value);
    try {
        const data = await AdminUI.api(`doctors.php?q=${q}&approval=${app}&active=${act}&page=${page}`);
        document.getElementById('docTableBody').innerHTML = data.items.length ? data.items.map(d => {
            const active = Number(d.is_active) === 1;
            const morning = (d.morning_from && d.morning_to) ? `${d.morning_from}–${d.morning_to}` : '—';
            const evening = (d.evening_from && d.evening_to) ? `${d.evening_from}–${d.evening_to}` : '—';
            return `
                <tr>
                    <td>
                        <strong>${AdminUI.esc(d.name || 'Pending Setup')}</strong><br>
                        <small style="color:#64748B;">${AdminUI.esc(d.country_code + ' ' + d.phone)}</small>
                        ${d.alt_phone ? `<br><small style="color:#64748B;">Alt: ${AdminUI.esc(d.alt_phone)}</small>` : ''}
                    </td>
                    <td><strong>${AdminUI.esc(d.hospital_name || '—')}</strong>${d.city ? `<br><small style="color:#64748B;">${AdminUI.esc(d.city)}${d.pincode ? ' - ' + AdminUI.esc(d.pincode) : ''}</small>` : ''}<br><small style="color:#0C828E;">${AdminUI.esc(d.specialization || '—')}</small></td>
                    <td><small>Morning: ${AdminUI.esc(morning)}<br>Evening: ${AdminUI.esc(evening)}<br>Days: ${AdminUI.esc(d.available_days || '—')}</small></td>
                    <td>${AdminUI.statusBadge(d.approval_status)}${d.id_proof_photo ? `<br><small style="color:#10B981;font-weight:600;">ID Proof ✓</small>` : `<br><small style="color:#F59E0B;">No ID Proof</small>`}</td>
                    <td>${AdminUI.statusBadge(active ? 'Active' : 'Inactive')}</td>
                    <td>
                        <div class="table-actions">
                            <button class="btn btn-sm btn-secondary" onclick="viewDoctor(${d.id})">View</button>
                            <button class="btn btn-sm btn-primary" onclick="editDoctor(${d.id})">Edit</button>
                            ${d.approval_status !== 'approved' ? `<button class="btn btn-sm btn-success" onclick="setDocApproval(${d.id}, 'approve')">Approve</button>` : ''}
                            ${d.approval_status !== 'rejected' ? `<button class="btn btn-sm btn-danger" onclick="setDocApproval(${d.id}, 'reject')">Reject</button>` : ''}
                            <button class="btn btn-sm ${active ? 'btn-warning' : 'btn-success'}" onclick="toggleDoctor(${d.id}, ${!active})">${active ? 'Deactivate' : 'Activate'}</button>
                        </div>
                    </td>
                </tr>`;
        }).join('') : '<tr><td colspan="6">No doctors found.</td></tr>';

        document.getElementById('docPagination').innerHTML = `
            <span style="color:#64748B;font-size:13px;">Page ${data.page} of ${data.total_pages} (${data.total} total)</span>
            <button class="btn btn-sm btn-secondary" ${data.page <= 1 ? 'disabled' : ''} onclick="loadDoctors(${data.page - 1})">Prev</button>
            <button class="btn btn-sm btn-secondary" ${data.page >= data.total_pages ? 'disabled' : ''} onclick="loadDoctors(${data.page + 1})">Next</button>
        `;
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function viewDoctor(id) {
    try {
        const d = await AdminUI.api(`doctors.php?id=${id}`);
        const doc = d.doctor;
        const hist = d.consultations.map(a => `<li>${AdminUI.esc(a.appointment_date)} (${AdminUI.esc(a.appointment_time)}) — ${AdminUI.esc(a.customer_name)} [${AdminUI.esc(a.status)}]</li>`).join('') || '<li>No consultation history yet</li>';
        const backendRoot = (window.ADMIN_BASE_PATH || '/diacare_full_stack/Admin_website').replace(/\/Admin_website\/?$/, '') + '/backend/';
        const idProofHtml = doc.id_proof_photo
            ? `<div style="margin-top:6px;"><a href="${AdminUI.esc(backendRoot + doc.id_proof_photo)}" target="_blank" style="display:inline-block;"><img src="${AdminUI.esc(backendRoot + doc.id_proof_photo)}" alt="Doctor ID Proof" style="max-width:100%;max-height:220px;border-radius:10px;border:1px solid rgba(148,163,184,0.3);object-fit:contain;"></a><br><small style="color:#64748B;">Click image to open full size</small></div>`
            : `<div style="color:#F59E0B;font-size:13px;margin-top:4px;">No ID proof uploaded yet.</div>`;
        AdminUI.openModal(`Doctor: ${doc.name || doc.phone}`, `
            <div style="display:grid;gap:10px;">
                <div><strong>Phone:</strong> ${AdminUI.esc(doc.country_code + ' ' + doc.phone)} | <strong>Alt Phone:</strong> ${AdminUI.esc(doc.alt_phone || 'None')}</div>
                <div><strong>Hospital:</strong> ${AdminUI.esc(doc.hospital_name || 'N/A')} | <strong>Specialization:</strong> ${AdminUI.esc(doc.specialization || 'N/A')}</div>
                <div><strong>Morning:</strong> ${AdminUI.esc(doc.morning_from || '—')} to ${AdminUI.esc(doc.morning_to || '—')} | <strong>Evening:</strong> ${AdminUI.esc(doc.evening_from || '—')} to ${AdminUI.esc(doc.evening_to || '—')}</div>
                <div><strong>Available Days:</strong> ${AdminUI.esc(doc.available_days || '—')}</div>
                <div><strong>Approval:</strong> ${AdminUI.statusBadge(doc.approval_status)} | <strong>Active:</strong> ${AdminUI.statusBadge(Number(doc.is_active) === 1 ? 'Active' : 'Inactive')}</div>
                <div><strong>Doctor ID Proof:</strong>${idProofHtml}</div>
                <div><strong>Consultation History:</strong><ul style="margin-left:18px;margin-top:4px;">${hist}</ul></div>
            </div>
        `, `
            <button class="btn btn-secondary" onclick="AdminUI.closeModal()">Close</button>
            ${doc.approval_status !== 'approved' ? `<button class="btn btn-success" onclick="AdminUI.closeModal();setDocApproval(${doc.id}, 'approve')">Approve Doctor</button>` : ''}
            ${doc.approval_status !== 'rejected' ? `<button class="btn btn-danger" onclick="AdminUI.closeModal();setDocApproval(${doc.id}, 'reject')">Reject</button>` : ''}
        `);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function editDoctor(id) {
    try {
        const d = await AdminUI.api(`doctors.php?id=${id}`);
        const doc = d.doctor;
        AdminUI.openModal(`Edit Doctor: ${doc.name || doc.phone}`, `
            <form id="editDocForm">
                <div class="form-row">
                    <div class="form-group"><label>Doctor Name</label><input type="text" name="name" value="${AdminUI.esc(doc.name || '')}" required></div>
                    <div class="form-group"><label>Specialization</label><input type="text" name="specialization" value="${AdminUI.esc(doc.specialization || '')}" required></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Hospital Name</label><input type="text" name="hospital_name" value="${AdminUI.esc(doc.hospital_name || '')}" required></div>
                    <div class="form-group"><label>Alt Phone</label><input type="text" name="alt_phone" value="${AdminUI.esc(doc.alt_phone || '')}"></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>City / Area</label><input type="text" name="city" value="${AdminUI.esc(doc.city || '')}" placeholder="e.g., Madurai"></div>
                    <div class="form-group"><label>Pincode</label><input type="text" name="pincode" value="${AdminUI.esc(doc.pincode || '')}" placeholder="e.g., 625001"></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Morning From</label><input type="text" name="morning_from" value="${AdminUI.esc(doc.morning_from || '')}" placeholder="09:00 AM"></div>
                    <div class="form-group"><label>Morning To</label><input type="text" name="morning_to" value="${AdminUI.esc(doc.morning_to || '')}" placeholder="01:00 PM"></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Evening From</label><input type="text" name="evening_from" value="${AdminUI.esc(doc.evening_from || '')}" placeholder="05:00 PM"></div>
                    <div class="form-group"><label>Evening To</label><input type="text" name="evening_to" value="${AdminUI.esc(doc.evening_to || '')}" placeholder="09:00 PM"></div>
                </div>
                <div class="form-group"><label>Available Days (comma-separated)</label><input type="text" name="available_days" value="${AdminUI.esc(doc.available_days || '')}" placeholder="Mon,Tue,Wed,Thu,Fri"></div>
            </form>
        `, `
            <button class="btn btn-secondary" onclick="AdminUI.closeModal()">Cancel</button>
            <button class="btn btn-primary" onclick="saveDoctor(${id})">Save Changes</button>
        `);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function saveDoctor(id) {
    const payload = { id, ...Object.fromEntries(new FormData(document.getElementById('editDocForm')).entries()) };
    try {
        await AdminUI.api('doctors.php', { method: 'PUT', body: JSON.stringify(payload) });
        AdminUI.closeModal();
        AdminUI.toast('Doctor profile updated.');
        loadDoctors(docPage);
    } catch (err) { AdminUI.toast(err.message, true); }
}

function setDocApproval(id, action) {
    AdminUI.confirmAction(
        action === 'approve' ? 'Approve Doctor' : 'Reject Doctor',
        `Confirm ${action} for this doctor registration?`,
        async () => {
            await AdminUI.api('doctors.php', { method: 'POST', body: JSON.stringify({ action, id }) });
            AdminUI.toast(`Doctor ${action}d.`);
            loadDoctors(docPage);
        },
        action === 'reject'
    );
}

function toggleDoctor(id, isActive) {
    AdminUI.confirmAction(
        isActive ? 'Activate Doctor' : 'Deactivate Doctor',
        `Are you sure you want to ${isActive ? 'activate' : 'deactivate'} this doctor?`,
        async () => {
            await AdminUI.api('doctors.php', { method: 'POST', body: JSON.stringify({ action: 'toggle_status', id, is_active: isActive }) });
            AdminUI.toast('Doctor status updated.');
            loadDoctors(docPage);
        },
        !isActive
    );
}

document.getElementById('docSearch').addEventListener('keydown', e => { if (e.key === 'Enter') loadDoctors(1); });
document.addEventListener('DOMContentLoaded', () => loadDoctors(1));
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
