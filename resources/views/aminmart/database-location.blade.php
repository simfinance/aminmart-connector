<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <title>Lokasi Database | Aminmart Connector</title>

    <style>
        :root {
            color-scheme: light;
            font-family: Arial, Helvetica, sans-serif;
            color: #172033;
            background: #f4f6fa;
        }

        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            padding: 40px 20px;
        }

        .page {
            width: 100%;
            max-width: 860px;
            margin: 0 auto;
        }

        .page-header {
            margin-bottom: 28px;
        }

        .eyebrow {
            margin: 0 0 10px;
            color: #64748b;
            font-size: 12px;
            font-weight: 700;
            letter-spacing: 1.4px;
            text-transform: uppercase;
        }

        h1 {
            margin: 0;
            font-size: 30px;
            line-height: 1.25;
        }

        .subtitle {
            max-width: 650px;
            margin: 12px 0 0;
            color: #64748b;
            font-size: 15px;
            line-height: 1.7;
        }

        .panel {
            padding: 28px;
            border: 1px solid #e2e8f0;
            border-radius: 14px;
            background: #ffffff;
            box-shadow: 0 8px 28px rgba(15, 23, 42, 0.04);
        }

        .section-title {
            margin: 0 0 8px;
            font-size: 18px;
            font-weight: 700;
        }

        .section-description {
            margin: 0 0 22px;
            color: #64748b;
            font-size: 14px;
            line-height: 1.6;
        }

        .field-label {
            display: block;
            margin-bottom: 9px;
            font-size: 13px;
            font-weight: 700;
        }

        .path-input {
            display: block;
            width: 100%;
            min-height: 48px;
            padding: 12px 14px;
            border: 1px solid #cbd5e1;
            border-radius: 8px;
            outline: none;
            background: #ffffff;
            color: #0f172a;
            font-family: Consolas, monospace;
            font-size: 14px;
        }

        .path-input:focus {
            border-color: #2563eb;
            box-shadow: 0 0 0 3px rgba(37, 99, 235, 0.12);
        }

        .help-text {
            margin: 9px 0 0;
            color: #64748b;
            font-size: 12px;
            line-height: 1.6;
        }

        .error-text {
            margin: 10px 0 0;
            color: #b91c1c;
            font-size: 13px;
            line-height: 1.5;
        }

        .success-alert {
            margin-bottom: 20px;
            padding: 13px 15px;
            border: 1px solid #bbf7d0;
            border-radius: 8px;
            background: #f0fdf4;
            color: #166534;
            font-size: 14px;
        }

        .action-row {
            display: flex;
            justify-content: flex-end;
            margin-top: 22px;
        }

        .save-button {
            min-height: 44px;
            padding: 0 20px;
            border: 0;
            border-radius: 8px;
            background: #1d4ed8;
            color: #ffffff;
            cursor: pointer;
            font-size: 14px;
            font-weight: 700;
        }

        .save-button:hover {
            background: #1e40af;
        }

        .status-panel {
            margin-top: 20px;
            padding: 20px;
            border: 1px solid #e2e8f0;
            border-radius: 10px;
            background: #f8fafc;
        }

        .status-heading {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            margin-bottom: 14px;
        }

        .status-heading h2 {
            margin: 0;
            font-size: 15px;
        }

        .status-badge {
            display: inline-flex;
            align-items: center;
            padding: 5px 9px;
            border-radius: 999px;
            background: #dcfce7;
            color: #166534;
            font-size: 11px;
            font-weight: 700;
        }

        .status-badge.invalid {
            background: #fee2e2;
            color: #991b1b;
        }

        .active-path {
            overflow-wrap: anywhere;
            margin: 0;
            color: #334155;
            font-family: Consolas, monospace;
            font-size: 13px;
            line-height: 1.6;
        }

        .file-list {
            width: 100%;
            margin-top: 18px;
            border-collapse: collapse;
            font-size: 13px;
        }

        .file-list th,
        .file-list td {
            padding: 10px 8px;
            border-top: 1px solid #e2e8f0;
            text-align: left;
        }

        .file-list th {
            color: #64748b;
            font-size: 11px;
            text-transform: uppercase;
        }

        .file-size {
            text-align: right !important;
            white-space: nowrap;
        }

        .notice {
            margin-top: 20px;
            padding: 14px 16px;
            border-left: 3px solid #d97706;
            border-radius: 4px;
            background: #fffbeb;
            color: #92400e;
            font-size: 13px;
            line-height: 1.6;
        }

        @media (max-width: 600px) {
            body {
                padding: 24px 14px;
            }

            .panel {
                padding: 20px;
            }

            h1 {
                font-size: 25px;
            }

            .action-row {
                justify-content: stretch;
            }

            .save-button {
                width: 100%;
            }
        }
    </style>
</head>
<body>
    <main class="page">
        <header class="page-header">
            <p class="eyebrow">Aminmart Connector</p>
            <h1>Lokasi Database POS</h1>
            <p class="subtitle">
                Tentukan folder database Aminmart yang akan dibaca aplikasi.
                Lokasi dapat diganti kapan saja tanpa mengubah file konfigurasi .env.
            </p>
        </header>

        <section class="panel">
            @if (session('success'))
                <div class="success-alert">
                    {{ session('success') }}
                </div>
            @endif

            <h2 class="section-title">Pilih folder sumber data</h2>
            <p class="section-description">
                Masukkan alamat folder yang berisi file database MyISAM.
                Aplikasi akan memeriksa file yang diperlukan sebelum menyimpan lokasi.
            </p>

            <form method="POST" action="{{ route('aminmart.settings.database.update') }}">
                @csrf

                <label class="field-label" for="database_path">
                    Lokasi folder database
                </label>

                <input
                    class="path-input"
                    id="database_path"
                    name="database_path"
                    type="text"
                    value="{{ old('database_path', $activePath) }}"
                    placeholder="Contoh: C:/xampp/mysql/data/INVENTORY"
                    autocomplete="off"
                    required
                >

                <p class="help-text">
                    Masukkan path folder, bukan path file. Gunakan folder yang berisi
                    djual.frm, djual.MYD, dan djual.MYI.
                </p>

                @error('database_path')
                    <p class="error-text">{{ $message }}</p>
                @enderror

                <div class="action-row">
                    <button class="save-button" type="submit">
                        Validasi dan Simpan Lokasi
                    </button>
                </div>
            </form>

            <div class="status-panel">
                <div class="status-heading">
                    <h2>Status lokasi aktif</h2>

                    @if ($inspection)
                        <span class="status-badge">FILE CHECK OK</span>
                    @else
                        <span class="status-badge invalid">FILE BELUM SIAP</span>
                    @endif
                </div>

                <p class="active-path">{{ $activePath }}</p>

                @if ($inspection)
                    <table class="file-list">
                        <thead>
                            <tr>
                                <th>File</th>
                                <th class="file-size">Ukuran</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach ($inspection['files'] as $file)
                                <tr>
                                    <td>{{ basename($file['path']) }}</td>
                                    <td class="file-size">
                                        {{ number_format($file['size']) }} bytes
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @elseif ($inspectionError)
                    <p class="error-text">{{ $inspectionError }}</p>
                @endif
            </div>

            <div class="notice">
                <strong>Mode aman:</strong>
                aplikasi hanya memeriksa dan membaca file sumber.
                File database POS asli tidak akan diubah. Index pembacaan disimpan
                terpisah dari folder sumber.
            </div>
        </section>
    </main>
</body>
</html>
