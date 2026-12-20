<?php
require __DIR__ . '/../lib/app.php';

// Outside the web root: the documents are read by the recruiters, never served
const UPLOAD_DIR = '/var/www/uploads';
const FORBIDDEN = ['php', 'php3', 'php4', 'php5', 'php7', 'php8', 'phtml', 'phar', 'phps', 'htaccess'];

$message = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $file = $_FILES['document'] ?? null;
    if (!$file || $file['error'] !== UPLOAD_ERR_OK) {
        $message = '<p class="err">Please attach your resume.</p>';
    } else {
        // full_path keeps the folders of a document sent from a folder upload
        $name = $file['full_path'];
        $extension = strtolower(pathinfo($name, PATHINFO_EXTENSION));
        if (in_array($extension, FORBIDDEN, true) || str_starts_with(basename($name), '.ht')) {
            $message = '<p class="err">This type of file is not accepted.</p>';
        } else {
            $target = UPLOAD_DIR . '/' . $name;
            @mkdir(dirname($target), 0770, true);
            if (move_uploaded_file($file['tmp_name'], $target)) {
                db()->prepare('INSERT INTO site_applications (name, email, document) VALUES (?, ?, ?)')
                    ->execute([$_POST['name'] ?? '', $_POST['email'] ?? '', $target]);
                $message = '<p class="ok">Thank you! Your document was saved as ' . h($target) . '.</p>';
            } else {
                $message = '<p class="err">Your document could not be saved to ' . h($target) . '.</p>';
            }
        }
    }
}
page('Careers', <<<HTML
<main><h2>Join AiroCorp</h2>
<p>We are hiring B1/B2 licensed engineers, cabin designers and IT staff. Send us your resume.</p>
<div class="card">{$message}
<form method="post" enctype="multipart/form-data">
<input name="name" placeholder="Full name" required>
<input name="email" type="email" placeholder="Email" required>
<input name="document" type="file" required>
<button>Send my application</button></form></div></main>
HTML);
