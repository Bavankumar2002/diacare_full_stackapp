        </main>
    </div>
</div>

<!-- Global Modal -->
<div id="globalModal" class="modal-backdrop hidden" onclick="if(event.target===this) AdminUI.closeModal()">
    <div class="modal-box">
        <div class="modal-head">
            <h3 id="globalModalTitle">Details</h3>
            <button type="button" class="close-btn" onclick="AdminUI.closeModal()">&times;</button>
        </div>
        <div id="globalModalBody" class="modal-body"></div>
        <div id="globalModalFoot" class="modal-foot"></div>
    </div>
</div>

<!-- Toast Container -->
<div id="toastContainer" class="toast-container"></div>

<script src="<?= admin_escape(ADMIN_BASE_PATH) ?>/frontend/assets/js/admin.js?v=<?= @filemtime(__DIR__ . '/../assets/js/admin.js') ?: time() ?>"></script>
</body>
</html>
