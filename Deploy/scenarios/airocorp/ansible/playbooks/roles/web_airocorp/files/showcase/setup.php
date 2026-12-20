<?php
// Run by Ansible (CLI): creates the tables of the site and its content, if they are missing
require __DIR__ . '/lib/app.php';
$db = db();
$db->exec("IF OBJECT_ID('site_activities') IS NULL CREATE TABLE site_activities (
    position INT PRIMARY KEY, name NVARCHAR(80) NOT NULL, summary NVARCHAR(400) NOT NULL, aircraft NVARCHAR(120) NOT NULL)");
$db->exec("IF OBJECT_ID('site_news') IS NULL CREATE TABLE site_news (
    id INT IDENTITY PRIMARY KEY, title NVARCHAR(120) NOT NULL, published DATE NOT NULL, body NVARCHAR(600) NOT NULL)");
$db->exec("IF OBJECT_ID('site_applications') IS NULL CREATE TABLE site_applications (
    id INT IDENTITY PRIMARY KEY, name NVARCHAR(100), email NVARCHAR(120), document NVARCHAR(400),
    received DATETIME2 NOT NULL DEFAULT SYSDATETIME())");
if (!$db->query('SELECT COUNT(*) FROM site_activities')->fetchColumn()) {
    $insert = $db->prepare('INSERT INTO site_activities VALUES (?, ?, ?, ?)');
    foreach ([
        [1, 'Maintenance, Repair & Overhaul', 'A-checks to heavy C-checks in our two Toulouse hangars, EASA Part-145 approved.', 'narrow-body and regional jets'],
        [2, 'Cabin retrofit', 'New seats, in-flight entertainment and connectivity, from design to certification.', 'wide-body and long-haul fleets'],
        [3, 'Engineering & certification', 'Repairs, modifications and their approval for operators of wide-body aircraft.', 'wide-body aircraft'],
        [4, 'Training', 'Type rating courses and B1/B2 technician training in our Lyon campus.', 'narrow-body and wide-body fleets'],
        [5, 'Spare parts logistics', 'AOG desk available 24/7 and a pool of rotable parts across Europe.', 'All models'],
    ] as $row) {
        $insert->execute($row);
    }
}
if (!$db->query('SELECT COUNT(*) FROM site_news')->fetchColumn()) {
    $insert = $db->prepare('INSERT INTO site_news (title, published, body) VALUES (?, ?, ?)');
    foreach ([
        ['Wide-body cabin refresh delivered', '2026-11-28', 'The first of four long-haul aircraft leaves our hangar with a brand new business class.'],
        ['New maintenance line in Toulouse', '2026-10-15', 'A third maintenance line opens for the wide-body aircraft of our long-haul customers.'],
        ['We are hiring', '2026-09-02', '40 positions open in maintenance, engineering and IT. Apply on the careers page.'],
    ] as $row) {
        $insert->execute($row);
    }
}
echo "ok\n";
