<?php
// Shared code of the AiroCorp showcase site: database connection and page layout

function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $c = require __DIR__ . '/../config/database.php';
        $dsn = sprintf('sqlsrv:Server=%s,%d;Database=%s;Encrypt=%s;TrustServerCertificate=%s',
            $c['host'], $c['port'], $c['database'], $c['encrypt'], $c['trust_server_certificate']);
        $pdo = new PDO($dsn, $c['username'], $c['password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
    }
    return $pdo;
}

function h(?string $s): string
{
    return htmlspecialchars((string) $s, ENT_QUOTES);
}

function page(string $title, string $body): void
{
    echo <<<HTML
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>{$title} - AiroCorp</title>
<style>
body{font-family:system-ui,sans-serif;margin:0;color:#1c2733;background:#f5f7fa}
header{background:#0b3d6e;color:#fff;padding:16px 40px;display:flex;justify-content:space-between;align-items:center}
header h1{font-size:1.3rem;margin:0} nav a{color:#fff;margin-left:22px;text-decoration:none}
.hero{background:linear-gradient(120deg,#0b3d6e,#1d6fb8);color:#fff;padding:60px 40px}
.hero h2{font-size:2rem;margin:0 0 10px}
main{max-width:1000px;margin:30px auto;padding:0 20px}
.cards{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:18px}
.card{background:#fff;border-radius:8px;padding:20px;box-shadow:0 1px 4px #0002}
.card h3{margin-top:0;color:#0b3d6e}
input,textarea,button{padding:8px;margin:5px 0;font-size:1rem;width:100%;box-sizing:border-box}
button{background:#0b3d6e;color:#fff;border:0;border-radius:4px;cursor:pointer;width:auto;padding:10px 22px}
.ok{color:#0a7a2f}.err{color:#b00020}
footer{text-align:center;color:#667;padding:30px;font-size:.9rem}
</style></head>
<body><header><h1>AiroCorp Aerospace Services</h1>
<nav><a href="/">Home</a><a href="/activities.php">Activities</a><a href="/team.php">Team</a><a href="/careers.php">Careers</a></nav></header>
{$body}
<footer>AiroCorp Aerospace Services - Toulouse, France - contact@airocorp.local</footer></body></html>
HTML;
}
