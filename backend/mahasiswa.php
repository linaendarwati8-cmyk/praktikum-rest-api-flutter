<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

// CORS untuk pengujian Flutter Web lokal
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=utf-8');

// Menangani preflight request
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function response(int $status, $data = null): void
{
    http_response_code($status);

    if ($data !== null) {
        echo json_encode(
            $data,
            JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES
        );
    }

    exit;
}

try {
    $pdo = database();
    $method = $_SERVER['REQUEST_METHOD'];

    // GET: Menampilkan semua mahasiswa
    if ($method === 'GET') {
        $stmt = $pdo->query(
            'SELECT * FROM mahasiswa ORDER BY id ASC'
        );

        response(200, $stmt->fetchAll());
    }

    // Membaca data JSON
    $input = json_decode(
        file_get_contents('php://input'),
        true
    );

    if (!is_array($input)) {
        response(400, ['message' => 'Format JSON tidak valid']);
    }

    // POST: Menambahkan mahasiswa
    if ($method === 'POST') {
        $required = ['nim', 'nama', 'prodi', 'semester', 'fakultas'];

        foreach ($required as $field) {
            if (!isset($input[$field]) || trim((string)$input[$field]) === '') {
                response(400, ['message' => "Field $field wajib diisi"]);
            }
        }

        $stmt = $pdo->prepare(
            'INSERT INTO mahasiswa (nim, nama, prodi, semester, fakultas)
             VALUES (:nim, :nama, :prodi, :semester, :fakultas)'
        );

        $stmt->execute([
            ':nim' => trim((string)$input['nim']),
            ':nama' => trim((string)$input['nama']),
            ':prodi' => trim((string)$input['prodi']),
            ':semester' => (int)$input['semester'],
            ':fakultas' => trim((string)$input['fakultas'])
        ]);

        response(201, [
            'message' => 'Mahasiswa berhasil ditambahkan',
            'id' => (int)$pdo->lastInsertId()
        ]);
    }

    // PUT dan PATCH: Mengubah data mahasiswa
    if ($method === 'PUT' || $method === 'PATCH') {
        $id = filter_var(
            $input['id'] ?? null,
            FILTER_VALIDATE_INT
        );

        if (!$id || $id < 1) {
            response(400, ['message' => 'ID mahasiswa tidak valid']);
        }

        $stmt = $pdo->prepare(
            'SELECT * FROM mahasiswa WHERE id = :id'
        );
        $stmt->execute([':id' => $id]);
        $mahasiswa = $stmt->fetch();

        if (!$mahasiswa) {
            response(404, ['message' => 'Mahasiswa tidak ditemukan']);
        }

        $fields = ['nim', 'nama', 'prodi', 'semester', 'fakultas'];

        if ($method === 'PUT') {
            foreach ($fields as $field) {
                if (!isset($input[$field]) || trim((string)$input[$field]) === '') {
                    response(400, ['message' => "Field $field wajib diisi"]);
                }
            }
        }

        foreach ($fields as $field) {
            if (array_key_exists($field, $input)) {
                if (trim((string)$input[$field]) === '') {
                    response(400, ['message' => "Field $field tidak boleh kosong"]);
                }

                $mahasiswa[$field] = $input[$field];
            }
        }

        $stmt = $pdo->prepare(
            'UPDATE mahasiswa
             SET nim = :nim,
                 nama = :nama,
                 prodi = :prodi,
                 semester = :semester,
                 fakultas = :fakultas
             WHERE id = :id'
        );

        $stmt->execute([
            ':nim' => trim((string)$mahasiswa['nim']),
            ':nama' => trim((string)$mahasiswa['nama']),
            ':prodi' => trim((string)$mahasiswa['prodi']),
            ':semester' => (int)$mahasiswa['semester'],
            ':fakultas' => trim((string)$mahasiswa['fakultas']),
            ':id' => $id
        ]);

        response(200, ['message' => 'Data mahasiswa berhasil diperbarui']);
    }

    // DELETE: Menghapus mahasiswa
    if ($method === 'DELETE') {
        $id = filter_var(
            $input['id'] ?? null,
            FILTER_VALIDATE_INT
        );

        if (!$id || $id < 1) {
            response(400, ['message' => 'ID mahasiswa tidak valid']);
        }

        $stmt = $pdo->prepare(
            'DELETE FROM mahasiswa WHERE id = :id'
        );
        $stmt->execute([':id' => $id]);

        if ($stmt->rowCount() === 0) {
            response(404, ['message' => 'Mahasiswa tidak ditemukan']);
        }

        response(204);
    }

    header('Allow: GET, POST, PUT, PATCH, DELETE, OPTIONS');
    response(405, ['message' => 'Metode tidak diizinkan']);

} catch (PDOException $e) {
    if ($e->getCode() === '23000') {
        response(409, ['message' => 'NIM sudah digunakan']);
    }

    error_log($e->getMessage());
    response(500, ['message' => 'Terjadi kesalahan database']);
} catch (Throwable $e) {
    error_log($e->getMessage());
    response(500, ['message' => 'Terjadi kesalahan server']);
}
