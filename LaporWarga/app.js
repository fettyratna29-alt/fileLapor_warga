// ==========================================================================
// STATE MANAGEMENT & GLOBALS
// ==========================================================================
let currentUser = null;
let activePage = 'splash';
let pageHistory = [];
let categoriesList = []; // Cache categories
let currentReports = []; // Cache current citizen/admin reports
let currentWargaFilter = 'all';

// ==========================================================================
// APP INITIALIZATION
// ==========================================================================
document.addEventListener('DOMContentLoaded', () => {
    // Start clock in status bar
    updateClock();
    setInterval(updateClock, 1000);

    // Initial session check
    checkSession();

    // Register Form Listeners
    setupFormListeners();
    setupImageUploadListener();
});

// Update the simulated clock
function updateClock() {
    const timeEl = document.getElementById('status-time');
    if (timeEl) {
        const now = new Date();
        let hours = now.getHours().toString().padStart(2, '0');
        let minutes = now.getMinutes().toString().padStart(2, '0');
        timeEl.textContent = `${hours}:${minutes}`;
    }
}

// Check session status on startup
async function checkSession() {
    try {
        const response = await fetch('api/auth.php?action=check');
        const result = await response.json();
        
        if (response.ok && result.status === 'success') {
            currentUser = result.data;
            if (currentUser.role === 'admin') {
                navigateTo('admin-dashboard');
            } else {
                navigateTo('home-warga');
            }
        } else {
            navigateTo('splash');
        }
    } catch (error) {
        console.error('Session check error:', error);
        navigateTo('splash');
    }
}

// ==========================================================================
// ROUTER & NAVIGATION
// ==========================================================================
function navigateTo(pageId, param = null) {
    const targetPage = document.getElementById(`page-${pageId}`);
    if (!targetPage) return;

    // Track history for back operations (exclude splash, login, register, and tab main pages)
    const tabPages = ['splash', 'login', 'register', 'home-warga', 'riwayat-warga', 'profile', 'admin-dashboard', 'admin-reports', 'admin-categories'];
    if (activePage !== pageId) {
        if (!tabPages.includes(pageId)) {
            pageHistory.push(activePage);
        } else {
            pageHistory = []; // Reset history stack when returning to tab pages
        }
    }

    // Hide all pages
    document.querySelectorAll('.app-page').forEach(page => {
        page.classList.remove('active');
    });

    // Show target page
    targetPage.classList.add('active');
    activePage = pageId;

    // Handle Nav Bars visibility & states
    toggleNavigation(pageId);

    // Initialize Page Data
    initPageData(pageId, param);
}

function goBackFromDetail() {
    if (pageHistory.length > 0) {
        const prev = pageHistory.pop();
        navigateTo(prev);
    } else {
        // Fallback
        if (currentUser && currentUser.role === 'admin') {
            navigateTo('admin-reports');
        } else {
            navigateTo('riwayat-warga');
        }
    }
}

// Decides which navbar to display and highlights active tab
function toggleNavigation(pageId) {
    const wargaNav = document.getElementById('warga-nav');
    const adminNav = document.getElementById('admin-nav');

    if (!currentUser) {
        wargaNav.classList.add('hidden');
        adminNav.classList.add('hidden');
        return;
    }

    if (currentUser.role === 'admin') {
        wargaNav.classList.add('hidden');
        adminNav.classList.remove('hidden');
        
        // Highlight active tab
        document.querySelectorAll('#admin-nav .nav-item').forEach(item => item.classList.remove('active'));
        if (pageId === 'admin-dashboard') {
            document.querySelector('#admin-nav button:nth-child(1)').classList.add('active');
        } else if (pageId === 'admin-reports' || pageId === 'detail-laporan' && pageHistory.includes('admin-reports')) {
            document.querySelector('#admin-nav button:nth-child(2)').classList.add('active');
        } else if (pageId === 'admin-categories') {
            document.querySelector('#admin-nav button:nth-child(3)').classList.add('active');
        } else if (pageId === 'profile') {
            document.querySelector('#admin-nav button:nth-child(4)').classList.add('active');
        }
    } else {
        adminNav.classList.add('hidden');
        wargaNav.classList.remove('hidden');

        // Highlight active tab
        document.querySelectorAll('#warga-nav .nav-item').forEach(item => item.classList.remove('active'));
        if (pageId === 'home-warga') {
            document.querySelector('#warga-nav button:nth-child(1)').classList.add('active');
        } else if (pageId === 'riwayat-warga' || pageId === 'detail-laporan' && pageHistory.includes('riwayat-warga')) {
            document.querySelector('#warga-nav button:nth-child(2)').classList.add('active');
        } else if (pageId === 'buat-laporan') {
            document.querySelector('#warga-nav button:nth-child(3)').classList.add('active');
        } else if (pageId === 'profile') {
            document.querySelector('#warga-nav button:nth-child(4)').classList.add('active');
        }
    }
}

// Initialize specific page contents upon landing
function initPageData(pageId, param) {
    switch (pageId) {
        case 'home-warga':
            fetchCategories(); // Cache categories
            fetchWargaHomeData();
            break;
        case 'buat-laporan':
            populateCategoryDropdown('lapor-kategori');
            document.getElementById('lapor-tanggal').valueAsDate = new Date();
            resetBuatLaporanForm();
            break;
        case 'riwayat-warga':
            if (param) currentWargaFilter = param;
            // Update filter pills active class
            document.querySelectorAll('#page-riwayat-warga .pill').forEach(pill => {
                pill.classList.toggle('active', pill.dataset.filter === currentWargaFilter);
            });
            fetchWargaReports();
            break;
        case 'detail-laporan':
            fetchReportDetail(param);
            break;
        case 'profile':
            loadProfileData();
            break;
        case 'admin-dashboard':
            fetchCategories(); // Cache categories
            fetchAdminDashboardData();
            break;
        case 'admin-reports':
            populateCategoryDropdown('admin-filter-category', true);
            fetchAdminReports();
            break;
        case 'admin-categories':
            fetchCategoriesPageData();
            break;
    }
}

// ==========================================================================
// TOAST NOTIFICATIONS & SPINNERS
// ==========================================================================
function showToast(message, type = 'info') {
    const toast = document.getElementById('toast');
    toast.textContent = message;
    toast.className = `toast show ${type}`;

    setTimeout(() => {
        toast.classList.remove('show');
    }, 3000);
}

// Helper to set button loading states
function setButtonLoading(formEl, isLoading) {
    const btn = formEl.querySelector('.btn-loading-target');
    if (!btn) return;
    if (isLoading) {
        btn.classList.add('loading');
    } else {
        btn.classList.remove('loading');
    }
}

// ==========================================================================
// FORM HANDLING & API INTEGRATIONS
// ==========================================================================
function setupFormListeners() {
    // LOGIN FORM
    document.getElementById('form-login').addEventListener('submit', async (e) => {
        e.preventDefault();
        const identity = document.getElementById('login-identity').value.trim();
        const password = document.getElementById('login-password').value;

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/auth.php?action=login', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ identity, password })
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                currentUser = result.data;
                showToast("Login berhasil!", "success");
                
                // Clear form
                e.target.reset();

                // Route
                if (currentUser.role === 'admin') {
                    navigateTo('admin-dashboard');
                } else {
                    navigateTo('home-warga');
                }
            } else {
                showToast(result.message || "Email/NIK atau Password salah.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // REGISTER FORM
    document.getElementById('form-register').addEventListener('submit', async (e) => {
        e.preventDefault();
        const nik = document.getElementById('reg-nik').value.trim();
        const nama = document.getElementById('reg-nama').value.trim();
        const email = document.getElementById('reg-email').value.trim();
        const no_telepon = document.getElementById('reg-telepon').value.trim();
        const password = document.getElementById('reg-password').value;

        // Validations client-side
        if (!/^[0-9]{16}$/.test(nik)) {
            showToast("NIK harus terdiri dari 16 digit angka.", "error");
            return;
        }

        if (password.length < 6) {
            showToast("Password minimal 6 karakter.", "error");
            return;
        }

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/auth.php?action=register', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ nik, nama, email, no_telepon, password })
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                e.target.reset();
                navigateTo('login');
            } else {
                showToast(result.message || "Pendaftaran gagal.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // CREATE REPORT FORM
    document.getElementById('form-buat-laporan').addEventListener('submit', async (e) => {
        e.preventDefault();
        
        const formData = new FormData();
        formData.append('judul', document.getElementById('lapor-judul').value.trim());
        formData.append('category_id', document.getElementById('lapor-kategori').value);
        formData.append('tanggal_kejadian', document.getElementById('lapor-tanggal').value);
        formData.append('isi_laporan', document.getElementById('lapor-isi').value.trim());
        
        const fileInput = document.getElementById('lapor-foto');
        if (fileInput.files.length > 0) {
            // Check size on client-side
            if (fileInput.files[0].size > 2 * 1024 * 1024) {
                showToast("Ukuran foto maksimal 2MB.", "error");
                return;
            }
            formData.append('foto', fileInput.files[0]);
        }

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/reports.php?action=create', {
                method: 'POST',
                body: formData
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                e.target.reset();
                resetImagePreview();
                navigateTo('riwayat-warga', 'all');
            } else {
                showToast(result.message || "Gagal mengirim pengaduan.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // PROFILE UPDATE FORM
    document.getElementById('form-profile-update').addEventListener('submit', async (e) => {
        e.preventDefault();
        const nama = document.getElementById('profile-edit-name').value.trim();
        const email = document.getElementById('profile-edit-email').value.trim();
        const no_telepon = document.getElementById('profile-edit-phone').value.trim();

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/profile.php?action=update', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ nama, email, no_telepon })
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                currentUser.nama = nama;
                currentUser.email = email;
                currentUser.no_telepon = no_telepon;
                
                // Update names in visual frames
                loadProfileData();
            } else {
                showToast(result.message || "Gagal memperbarui profil.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // CHANGE PASSWORD FORM
    document.getElementById('form-change-password').addEventListener('submit', async (e) => {
        e.preventDefault();
        const current_password = document.getElementById('pwd-current').value;
        const new_password = document.getElementById('pwd-new').value;

        if (new_password.length < 6) {
            showToast("Password baru minimal 6 karakter.", "error");
            return;
        }

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/profile.php?action=change_password', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ current_password, new_password })
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                e.target.reset();
            } else {
                showToast(result.message || "Gagal mengubah password.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // ADMIN UPDATE STATUS FORM
    document.getElementById('form-update-status').addEventListener('submit', async (e) => {
        e.preventDefault();
        const reportId = e.target.dataset.reportId;
        const status = document.getElementById('admin-update-status').value;
        const catatan_admin = document.getElementById('admin-feedback-note').value.trim();

        setButtonLoading(e.target, true);

        try {
            const response = await fetch('api/reports.php?action=update_status', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ id: reportId, status, catatan_admin })
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                // Reload report details
                fetchReportDetail(reportId);
            } else {
                showToast(result.message || "Gagal memperbarui status.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });

    // ADMIN CATEGORY FORM
    document.getElementById('form-category').addEventListener('submit', async (e) => {
        e.preventDefault();
        const categoryId = document.getElementById('category-edit-id').value;
        const nama_kategori = document.getElementById('category-name-input').value.trim();
        
        const isEdit = categoryId !== '';
        const url = isEdit ? 'api/categories.php?action=update' : 'api/categories.php?action=create';
        const body = isEdit ? { id: categoryId, nama_kategori } : { nama_kategori };

        setButtonLoading(e.target, true);

        try {
            const response = await fetch(url, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(body)
            });
            const result = await response.json();

            if (response.ok && result.status === 'success') {
                showToast(result.message, "success");
                resetCategoryForm();
                fetchCategoriesPageData();
            } else {
                showToast(result.message || "Operasi kategori gagal.", "error");
            }
        } catch (error) {
            showToast("Gagal menghubungi server.", "error");
        } finally {
            setButtonLoading(e.target, false);
        }
    });
}

// LOGOUT OPERATION
async function handleLogout() {
    try {
        const response = await fetch('api/auth.php?action=logout');
        if (response.ok) {
            currentUser = null;
            showToast("Logout berhasil.", "success");
            navigateTo('splash');
        } else {
            showToast("Logout gagal.", "error");
        }
    } catch (error) {
        showToast("Kesalahan koneksi internet.", "error");
    }
}

// ==========================================================================
// FILE UPLOAD AND PREVIEW INTERACTION
// ==========================================================================
function setupImageUploadListener() {
    const fileInput = document.getElementById('lapor-foto');
    const filenameText = document.getElementById('upload-filename-text');
    const previewContainer = document.getElementById('image-upload-preview');
    const previewImg = previewContainer.querySelector('img');
    const clearBtn = document.getElementById('btn-clear-image');

    fileInput.addEventListener('change', () => {
        if (fileInput.files.length > 0) {
            const file = fileInput.files[0];
            
            // Check client side size (2MB)
            if (file.size > 2 * 1024 * 1024) {
                showToast("Ukuran foto terlalu besar. Maksimal 2MB.", "error");
                fileInput.value = '';
                return;
            }

            filenameText.textContent = file.name;

            // Render Preview
            const reader = new FileReader();
            reader.onload = (e) => {
                previewImg.src = e.target.result;
                previewContainer.classList.remove('hidden');
            };
            reader.readAsDataURL(file);
        } else {
            resetImagePreview();
        }
    });

    clearBtn.addEventListener('click', () => {
        resetImagePreview();
    });
}

function resetImagePreview() {
    const fileInput = document.getElementById('lapor-foto');
    const filenameText = document.getElementById('upload-filename-text');
    const previewContainer = document.getElementById('image-upload-preview');
    
    fileInput.value = '';
    filenameText.textContent = "Pilih atau ambil foto";
    previewContainer.classList.add('hidden');
    previewContainer.querySelector('img').src = '';
}

function resetBuatLaporanForm() {
    document.getElementById('form-buat-laporan').reset();
    resetImagePreview();
}

// ==========================================================================
// DATA FETCHING & RENDERING (CITIZEN VIEWS)
// ==========================================================================

// Fetch categories from DB
async function fetchCategories() {
    try {
        const response = await fetch('api/categories.php?action=list');
        const result = await response.json();
        if (response.ok && result.status === 'success') {
            categoriesList = result.data;
        }
    } catch (error) {
        console.error('Error fetching categories:', error);
    }
}

// Populate category selection boxes
function populateCategoryDropdown(selectId, addAllOption = false) {
    const select = document.getElementById(selectId);
    if (!select) return;

    select.innerHTML = '';
    
    if (addAllOption) {
        const opt = document.createElement('option');
        opt.value = 'all';
        opt.textContent = 'Semua Kategori';
        select.appendChild(opt);
    } else {
        const opt = document.createElement('option');
        opt.value = '';
        opt.textContent = '-- Pilih Kategori --';
        select.appendChild(opt);
    }

    categoriesList.forEach(cat => {
        const opt = document.createElement('option');
        opt.value = cat.id;
        opt.textContent = cat.nama_kategori;
        select.appendChild(opt);
    });
}

// Fetch citizen home summaries and recent reports
async function fetchWargaHomeData() {
    // Set active user name in header
    document.getElementById('home-warga-name').textContent = currentUser.nama;

    try {
        const response = await fetch('api/reports.php?action=list');
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            const reports = result.data;
            currentReports = reports;

            // Generate Statistics summary
            let pendingCount = 0;
            let prosesCount = 0;
            let selesaiCount = 0;

            reports.forEach(rep => {
                if (rep.status === 'pending') pendingCount++;
                else if (rep.status === 'proses') prosesCount++;
                else if (rep.status === 'selesai') selesaiCount++;
            });

            document.getElementById('stat-warga-pending').textContent = pendingCount;
            document.getElementById('stat-warga-proses').textContent = prosesCount;
            document.getElementById('stat-warga-selesai').textContent = selesaiCount;

            // Render Recent 3 Reports
            const homeList = document.getElementById('home-warga-list');
            homeList.innerHTML = '';

            const recentReports = reports.slice(0, 3);
            if (recentReports.length === 0) {
                homeList.innerHTML = `
                    <div class="empty-state">
                        <div class="empty-icon">📂</div>
                        <p>Belum ada laporan yang Anda buat.</p>
                    </div>`;
                return;
            }

            recentReports.forEach(rep => {
                const card = createReportItemCard(rep);
                homeList.appendChild(card);
            });
        }
    } catch (error) {
        showToast("Gagal mengambil data laporan.", "error");
    }
}

// Fetch citizen reports for history page
async function fetchWargaReports() {
    try {
        const response = await fetch('api/reports.php?action=list');
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            currentReports = result.data;
            renderFilteredWargaReports();
        }
    } catch (error) {
        showToast("Gagal mengambil riwayat laporan.", "error");
    }
}

// Filter citizen reports by state
function filterWargaReports(status) {
    currentWargaFilter = status;
    
    // Highlight tab
    document.querySelectorAll('#page-riwayat-warga .pill').forEach(pill => {
        pill.classList.toggle('active', pill.dataset.filter === status);
    });

    renderFilteredWargaReports();
}

function renderFilteredWargaReports() {
    const listContainer = document.getElementById('warga-riwayat-list');
    listContainer.innerHTML = '';

    // Filter list
    let filtered = currentReports;
    if (currentWargaFilter !== 'all') {
        filtered = currentReports.filter(r => r.status === currentWargaFilter);
    }

    if (filtered.length === 0) {
        listContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-icon">📂</div>
                <p>Tidak ada laporan dengan status ini.</p>
            </div>`;
        return;
    }

    filtered.forEach(rep => {
        const card = createReportItemCard(rep);
        listContainer.appendChild(card);
    });
}

function searchWargaReports() {
    const query = document.getElementById('warga-search-input').value.toLowerCase().trim();
    const listContainer = document.getElementById('warga-riwayat-list');
    listContainer.innerHTML = '';

    let filtered = currentReports;
    if (currentWargaFilter !== 'all') {
        filtered = currentReports.filter(r => r.status === currentWargaFilter);
    }

    if (query !== '') {
        filtered = filtered.filter(r => 
            r.judul.toLowerCase().includes(query) || 
            r.isi_laporan.toLowerCase().includes(query) ||
            r.nama_kategori.toLowerCase().includes(query)
        );
    }

    if (filtered.length === 0) {
        listContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-icon">🔍</div>
                <p>Laporan tidak ditemukan.</p>
            </div>`;
        return;
    }

    filtered.forEach(rep => {
        const card = createReportItemCard(rep);
        listContainer.appendChild(card);
    });
}

// Helper: Build card element securely to avoid XSS injections!
function createReportItemCard(rep) {
    const card = document.createElement('div');
    card.className = `report-item-card ${rep.status}`;
    card.addEventListener('click', () => navigateTo('detail-laporan', rep.id));

    const header = document.createElement('div');
    header.className = 'card-header-row';

    const category = document.createElement('span');
    category.className = 'card-category';
    category.textContent = rep.nama_kategori;

    const badge = document.createElement('span');
    badge.className = `card-status-badge ${rep.status}`;
    badge.textContent = rep.status.toUpperCase();

    header.appendChild(category);
    header.appendChild(badge);

    const title = document.createElement('h4');
    title.textContent = rep.judul;

    const snippet = document.createElement('p');
    snippet.className = 'card-snippet';
    // Trim text length
    const desc = rep.isi_laporan;
    snippet.textContent = desc.length > 80 ? desc.substring(0, 80) + '...' : desc;

    const footer = document.createElement('div');
    footer.className = 'card-footer-row';

    const date = document.createElement('span');
    date.textContent = `📅 Kejadian: ${formatDateIndo(rep.tanggal_kejadian)}`;

    const idNum = document.createElement('span');
    idNum.textContent = `#LW-${rep.id}`;

    footer.appendChild(date);
    footer.appendChild(idNum);

    card.appendChild(header);
    card.appendChild(title);
    card.appendChild(snippet);
    card.appendChild(footer);

    return card;
}

// Format Date YYYY-MM-DD to Indonesian formatting
function formatDateIndo(dateStr) {
    if (!dateStr) return '';
    const parts = dateStr.split('-');
    if (parts.length !== 3) return dateStr;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    const d = parseInt(parts[2]);
    const m = parseInt(parts[1]) - 1;
    const y = parts[0];
    return `${d} ${months[m]} ${y}`;
}

// ==========================================================================
// DATA FETCHING & RENDERING (DETAIL PAGE)
// ==========================================================================
async function fetchReportDetail(reportId) {
    try {
        const response = await fetch(`api/reports.php?action=detail&id=${reportId}`);
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            const rep = result.data;
            renderReportDetail(rep);
        } else {
            showToast(result.message || "Gagal mengambil detail laporan.", "error");
            goBackFromDetail();
        }
    } catch (error) {
        showToast("Kesalahan server.", "error");
        goBackFromDetail();
    }
}

function renderReportDetail(rep) {
    // 1. Meta Details
    document.getElementById('detail-category').textContent = rep.nama_kategori;
    document.getElementById('detail-date').textContent = `Kejadian: ${formatDateIndo(rep.tanggal_kejadian)}`;
    document.getElementById('detail-title').textContent = rep.judul;
    document.getElementById('detail-content').textContent = rep.isi_laporan;

    // 2. Reporter Info
    const reporterBox = document.getElementById('detail-reporter-container');
    if (currentUser.role === 'admin') {
        reporterBox.classList.remove('hidden');
        document.getElementById('detail-reporter-name').textContent = rep.nama_pelapor;
        document.getElementById('detail-reporter-nik').textContent = rep.nik_pelapor;
        document.getElementById('detail-reporter-telp').textContent = rep.telp_pelapor;
    } else {
        reporterBox.classList.add('hidden');
    }

    // 3. Image Box
    const imgBox = document.getElementById('detail-image-box');
    const img = document.getElementById('detail-image');
    if (rep.foto) {
        imgBox.classList.remove('hidden');
        img.src = `api/uploads/${rep.foto}`;
    } else {
        imgBox.classList.add('hidden');
        img.src = '';
    }

    // 4. Timeline Progress Rendering
    const stepPending = document.getElementById('step-pending');
    const stepProses = document.getElementById('step-proses');
    const stepFinal = document.getElementById('step-final');
    const bulletFinal = document.getElementById('bullet-final');
    const textFinalTitle = document.getElementById('text-final-title');
    const textFinalDesc = document.getElementById('text-final-desc');

    // Reset status classes
    stepPending.className = 'timeline-step';
    stepProses.className = 'timeline-step';
    stepFinal.className = 'timeline-step';
    bulletFinal.textContent = '3';

    if (rep.status === 'pending') {
        stepPending.classList.add('active');
        textFinalTitle.textContent = 'Selesai';
        textFinalDesc.textContent = 'Laporan telah diselesaikan / ditindaklanjuti.';
    } else if (rep.status === 'proses') {
        stepPending.classList.add('active');
        stepProses.classList.add('active');
        textFinalTitle.textContent = 'Selesai';
        textFinalDesc.textContent = 'Laporan telah diselesaikan / ditindaklanjuti.';
    } else if (rep.status === 'selesai') {
        stepPending.classList.add('active');
        stepProses.classList.add('active');
        stepFinal.classList.add('success');
        textFinalTitle.textContent = 'Selesai';
        textFinalDesc.textContent = 'Laporan telah berhasil ditindaklanjuti.';
        bulletFinal.textContent = '✓';
    } else if (rep.status === 'ditolak') {
        stepPending.classList.add('active');
        stepFinal.classList.add('danger');
        textFinalTitle.textContent = 'Ditolak';
        textFinalDesc.textContent = 'Pengaduan Anda ditolak oleh Admin.';
        bulletFinal.textContent = '✗';
    }

    // 5. Admin Feedback Card
    const feedbackBox = document.getElementById('detail-feedback-box');
    if (rep.catatan_admin) {
        feedbackBox.classList.remove('hidden');
        document.getElementById('detail-feedback-text').textContent = rep.catatan_admin;
    } else {
        feedbackBox.classList.add('hidden');
    }

    // 6. Admin Control Actions Panel
    const adminAction = document.getElementById('detail-admin-action');
    if (currentUser.role === 'admin') {
        adminAction.classList.remove('hidden');
        
        // Prefill forms
        document.getElementById('form-update-status').dataset.reportId = rep.id;
        document.getElementById('admin-update-status').value = rep.status;
        document.getElementById('admin-feedback-note').value = rep.catatan_admin || '';
    } else {
        adminAction.classList.add('hidden');
    }
}

// ==========================================================================
// DATA FETCHING & RENDERING (PROFILE VIEWS)
// ==========================================================================
function loadProfileData() {
    if (!currentUser) return;

    // Fill profile card details
    document.getElementById('profile-name').textContent = currentUser.nama;
    document.getElementById('profile-role').textContent = currentUser.role === 'admin' ? 'Administrator' : 'Warga Negara';

    // Fill update profile forms
    document.getElementById('profile-nik').value = currentUser.nik;
    document.getElementById('profile-edit-name').value = currentUser.nama;
    document.getElementById('profile-edit-email').value = currentUser.email;
    document.getElementById('profile-edit-phone').value = currentUser.no_telepon;
}

// ==========================================================================
// DATA FETCHING & RENDERING (ADMIN VIEWS)
// ==========================================================================

// Dashboard stats loading
async function fetchAdminDashboardData() {
    document.getElementById('admin-name').textContent = currentUser.nama;

    try {
        const response = await fetch('api/reports.php?action=admin_stats');
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            const data = result.data;
            document.getElementById('stat-admin-total').textContent = data.total_laporan;
            document.getElementById('stat-admin-users').textContent = data.total_warga;
            
            document.getElementById('stat-admin-pending').textContent = data.pending;
            document.getElementById('stat-admin-proses').textContent = data.proses;
            document.getElementById('stat-admin-selesai').textContent = data.selesai;
            document.getElementById('stat-admin-ditolak').textContent = data.ditolak;
        }
    } catch (error) {
        showToast("Gagal mengambil statistik dashboard.", "error");
    }
}

// Fetch all reports in the system
async function fetchAdminReports() {
    try {
        const response = await fetch('api/reports.php?action=list');
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            currentReports = result.data;
            renderFilteredAdminReports();
        }
    } catch (error) {
        showToast("Gagal mengambil daftar laporan.", "error");
    }
}

function filterAdminReports() {
    renderFilteredAdminReports();
}

function searchAdminReports() {
    renderFilteredAdminReports();
}

function renderFilteredAdminReports() {
    const listContainer = document.getElementById('admin-reports-list');
    listContainer.innerHTML = '';

    const statusFilter = document.getElementById('admin-filter-status').value;
    const catFilter = document.getElementById('admin-filter-category').value;
    const searchQuery = document.getElementById('admin-search-input').value.toLowerCase().trim();

    let filtered = currentReports;

    // 1. Status Filter
    if (statusFilter !== 'all') {
        filtered = filtered.filter(r => r.status === statusFilter);
    }

    // 2. Category Filter
    if (catFilter !== 'all') {
        filtered = filtered.filter(r => r.category_id == catFilter);
    }

    // 3. Search text query (filters by report title, reporter name, and reporter NIK)
    if (searchQuery !== '') {
        filtered = filtered.filter(r => 
            r.judul.toLowerCase().includes(searchQuery) ||
            r.nama_pelapor.toLowerCase().includes(searchQuery) ||
            r.nik_pelapor.includes(searchQuery)
        );
    }

    if (filtered.length === 0) {
        listContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-icon">📁</div>
                <p>Tidak ada laporan warga yang cocok.</p>
            </div>`;
        return;
    }

    // Build lists
    filtered.forEach(rep => {
        const card = document.createElement('div');
        card.className = `report-item-card ${rep.status}`;
        card.addEventListener('click', () => navigateTo('detail-laporan', rep.id));

        const header = document.createElement('div');
        header.className = 'card-header-row';

        const category = document.createElement('span');
        category.className = 'card-category';
        category.textContent = rep.nama_kategori;

        const badge = document.createElement('span');
        badge.className = `card-status-badge ${rep.status}`;
        badge.textContent = rep.status.toUpperCase();

        header.appendChild(category);
        header.appendChild(badge);

        const title = document.createElement('h4');
        title.textContent = rep.judul;

        const pelaporLine = document.createElement('div');
        pelaporLine.style.fontSize = '12px';
        pelaporLine.style.fontWeight = '700';
        pelaporLine.style.color = 'var(--text-secondary)';
        pelaporLine.style.marginTop = '2px';
        pelaporLine.textContent = `Oleh: ${rep.nama_pelapor} (${rep.nik_pelapor})`;

        const snippet = document.createElement('p');
        snippet.className = 'card-snippet';
        const desc = rep.isi_laporan;
        snippet.textContent = desc.length > 85 ? desc.substring(0, 85) + '...' : desc;

        const footer = document.createElement('div');
        footer.className = 'card-footer-row';

        const date = document.createElement('span');
        date.textContent = `📅 Kejadian: ${formatDateIndo(rep.tanggal_kejadian)}`;

        const idNum = document.createElement('span');
        idNum.textContent = `#LW-${rep.id}`;

        footer.appendChild(date);
        footer.appendChild(idNum);

        card.appendChild(header);
        card.appendChild(title);
        card.appendChild(pelaporLine);
        card.appendChild(snippet);
        card.appendChild(footer);

        listContainer.appendChild(card);
    });
}

// Fetch categories and display them inside Category Management page
async function fetchCategoriesPageData() {
    await fetchCategories(); // Refresh cache

    const listContainer = document.getElementById('admin-categories-list');
    listContainer.innerHTML = '';

    if (categoriesList.length === 0) {
        listContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-icon">🏷️</div>
                <p>Belum ada kategori pengaduan.</p>
            </div>`;
        return;
    }

    categoriesList.forEach(cat => {
        const item = document.createElement('div');
        item.className = 'category-item';

        const name = document.createElement('span');
        name.className = 'category-name';
        name.textContent = cat.nama_kategori;

        const actions = document.createElement('div');
        actions.className = 'category-actions';

        // Edit Button
        const editBtn = document.createElement('button');
        editBtn.className = 'btn-cat-action';
        editBtn.textContent = '✏️';
        editBtn.title = 'Edit Kategori';
        editBtn.onclick = () => editCategoryForm(cat.id, cat.nama_kategori);

        // Delete Button
        const deleteBtn = document.createElement('button');
        deleteBtn.className = 'btn-cat-action';
        deleteBtn.textContent = '🗑️';
        deleteBtn.title = 'Hapus Kategori';
        deleteBtn.onclick = () => deleteCategory(cat.id);

        actions.appendChild(editBtn);
        actions.appendChild(deleteBtn);

        item.appendChild(name);
        item.appendChild(actions);

        listContainer.appendChild(item);
    });
}

function editCategoryForm(id, name) {
    document.getElementById('category-form-title').textContent = 'Edit Kategori';
    document.getElementById('category-edit-id').value = id;
    document.getElementById('category-name-input').value = name;
    document.getElementById('category-submit-btn').textContent = 'Simpan';
    document.getElementById('category-cancel-btn').classList.remove('hidden');
}

function resetCategoryForm() {
    document.getElementById('category-form-title').textContent = 'Tambah Kategori Baru';
    document.getElementById('category-edit-id').value = '';
    document.getElementById('category-name-input').value = '';
    document.getElementById('category-submit-btn').textContent = 'Tambah';
    document.getElementById('category-cancel-btn').classList.add('hidden');
}

async function deleteCategory(id) {
    if (!confirm('Apakah Anda yakin ingin menghapus kategori ini?')) return;

    try {
        const response = await fetch('api/categories.php?action=delete', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ id })
        });
        const result = await response.json();

        if (response.ok && result.status === 'success') {
            showToast(result.message, "success");
            fetchCategoriesPageData();
        } else {
            showToast(result.message || "Gagal menghapus kategori.", "error");
        }
    } catch (error) {
        showToast("Gagal menghubungi server.", "error");
    }
}
