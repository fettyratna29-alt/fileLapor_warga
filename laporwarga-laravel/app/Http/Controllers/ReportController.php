<?php

namespace App\Http\Controllers;

use App\Models\Report;
use App\Models\Category;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class ReportController extends Controller
{
    /**
     * List reports.
     */
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Report::with(['user', 'category'])
            ->orderBy('created_at', 'desc');

        if ($user && $user->role !== 'admin') {
            $query->where('user_id', $user->id);
        }

        $reports = $query->get()->map(function ($report) {
            return [
                'id' => $report->id,
                'user_id' => $report->user_id,
                'category_id' => $report->category_id,
                'judul' => $report->judul,
                'isi_laporan' => $report->isi_laporan,
                'foto' => $report->foto,
                'status' => $report->status,
                'catatan_admin' => $report->catatan_admin,
                'tanggal_kejadian' => $report->tanggal_kejadian,
                'created_at' => $report->created_at->toDateTimeString(),
                'nama_pelapor' => $report->user->nama ?? null,
                'nik_pelapor' => $report->user->nik ?? null,
                'telp_pelapor' => $report->user->no_telepon ?? null,
                'nama_kategori' => $report->category->nama_kategori ?? null,
            ];
        });

        return response()->json([
            'status' => 'success',
            'message' => 'Daftar laporan berhasil diambil.',
            'data' => $reports
        ], 200);
    }

    /**
     * Get detail of a report.
     */
    public function show(Request $request, $id)
    {
        $user = $request->user();
        $report = Report::with(['user', 'category'])->find($id);

        if (!$report) {
            return response()->json([
                'status' => 'error',
                'message' => 'Laporan tidak ditemukan.'
            ], 404);
        }

        // IDOR Protection: warga can only view their own reports
        if ($user->role !== 'admin' && $report->user_id !== $user->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak: Anda tidak berhak melihat laporan ini.'
            ], 403);
        }

        $reportData = [
            'id' => $report->id,
            'user_id' => $report->user_id,
            'category_id' => $report->category_id,
            'judul' => $report->judul,
            'isi_laporan' => $report->isi_laporan,
            'foto' => $report->foto,
            'status' => $report->status,
            'catatan_admin' => $report->catatan_admin,
            'tanggal_kejadian' => $report->tanggal_kejadian,
            'created_at' => $report->created_at->toDateTimeString(),
            'nama_pelapor' => $report->user->nama ?? null,
            'nik_pelapor' => $report->user->nik ?? null,
            'telp_pelapor' => $report->user->no_telepon ?? null,
            'nama_kategori' => $report->category->nama_kategori ?? null,
        ];

        return response()->json([
            'status' => 'success',
            'message' => 'Detail laporan berhasil diambil.',
            'data' => $reportData
        ], 200);
    }

    /**
     * Store a new report (Citizen only).
     */
    public function store(Request $request)
    {
        $user = $request->user();

        if ($user->role !== 'warga') {
            return response()->json([
                'status' => 'error',
                'message' => 'Hanya warga yang dapat membuat laporan.'
            ], 403);
        }

        $validator = Validator::make($request->all(), [
            'judul' => 'required|string|max:100',
            'isi_laporan' => 'required|string',
            'category_id' => 'required|integer|exists:categories,id',
            'tanggal_kejadian' => 'required|date_format:Y-m-d',
            'foto' => 'nullable|image|mimes:jpeg,png,jpg,gif,webp|max:2048', // max 2MB
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first()
            ], 422);
        }

        $fotoName = null;
        if ($request->hasFile('foto')) {
            $file = $request->file('foto');
            $fotoName = Str::random(32) . '.' . $file->getClientOriginalExtension();
            
            // Ensure public/uploads directory exists
            $uploadPath = public_path('uploads');
            if (!file_exists($uploadPath)) {
                mkdir($uploadPath, 0755, true);
            }

            $file->move($uploadPath, $fotoName);
        }

        Report::create([
            'user_id' => $user->id,
            'category_id' => $request->category_id,
            'judul' => $request->judul,
            'isi_laporan' => $request->isi_laporan,
            'foto' => $fotoName,
            'status' => 'pending',
            'tanggal_kejadian' => $request->tanggal_kejadian,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan pengaduan berhasil dikirim.'
        ], 201);
    }

    /**
     * Update report status (Admin only).
     */
    public function updateStatus(Request $request)
    {
        $user = $request->user();

        if ($user->role !== 'admin') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak: Anda tidak memiliki izin untuk halaman ini.'
            ], 403);
        }

        $validator = Validator::make($request->all(), [
            'id' => 'required|integer|exists:reports,id',
            'status' => 'required|string|in:pending,proses,selesai,ditolak',
            'catatan_admin' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first()
            ], 422);
        }

        $report = Report::find($request->id);
        $report->update([
            'status' => $request->status,
            'catatan_admin' => $request->catatan_admin,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Status laporan berhasil diperbarui.'
        ], 200);
    }

    /**
     * Admin Statistics dashboard values.
     */
    public function adminStats(Request $request)
    {
        $user = $request->user();

        if ($user->role !== 'admin') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak: Anda tidak memiliki izin untuk halaman ini.'
            ], 403);
        }

        $totalWarga = \App\Models\User::where('role', 'warga')->count();
        $totalLaporan = Report::count();
        $pending = Report::where('status', 'pending')->count();
        $proses = Report::where('status', 'proses')->count();
        $selesai = Report::where('status', 'selesai')->count();
        $ditolak = Report::where('status', 'ditolak')->count();

        return response()->json([
            'status' => 'success',
            'message' => 'Statistik admin berhasil diambil.',
            'data' => [
                'total_warga' => $totalWarga,
                'total_laporan' => $totalLaporan,
                'pending' => $pending,
                'proses' => $proses,
                'selesai' => $selesai,
                'ditolak' => $ditolak,
            ]
        ], 200);
    }

    /**
     * Server uploads files.
     */
    public function showImage($filename)
    {
        $path = public_path('uploads/' . $filename);
        
        if (!file_exists($path)) {
            abort(404);
        }

        return response()->file($path);
    }

    /**
     * Delete a report.
     */
    public function destroy(Request $request, $id)
    {
        $user = $request->user();
        $report = Report::find($id);

        if (!$report) {
            return response()->json([
                'status' => 'error',
                'message' => 'Laporan tidak ditemukan.'
            ], 404);
        }

        // Access Protection: admin can delete any, warga can only delete their own report
        if ($user->role !== 'admin' && $report->user_id !== $user->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak: Anda tidak berhak menghapus laporan ini.'
            ], 403);
        }

        // If report has photo, delete file from storage if exists
        if ($report->foto) {
            $photoPath = public_path('uploads/' . $report->foto);
            if (file_exists($photoPath)) {
                @unlink($photoPath);
            }
        }

        $report->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan berhasil dihapus.'
        ], 200);
    }
}
