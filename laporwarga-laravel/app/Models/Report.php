<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Report extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'category_id',
        'judul',
        'isi_laporan',
        'foto',
        'status',
        'catatan_admin',
        'tanggal_kejadian',
    ];

    /**
     * Relationship: A report belongs to a User.
     */
    public function user()
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Relationship: A report belongs to a Category.
     */
    public function category()
    {
        return $this->belongsTo(Category::class);
    }
}
