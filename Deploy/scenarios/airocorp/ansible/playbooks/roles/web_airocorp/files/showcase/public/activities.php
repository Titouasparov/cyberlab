<?php
require __DIR__ . '/../lib/app.php';

$cards = '';
foreach (db()->query('SELECT name, summary, aircraft FROM site_activities ORDER BY position') as $a) {
    $cards .= '<div class="card"><h3>' . h($a['name']) . '</h3><p>' . h($a['summary'])
        . '</p><p><strong>Aircraft:</strong> ' . h($a['aircraft']) . '</p></div>';
}
page('Activities', "<main><h2>Our activities</h2><div class=\"cards\">{$cards}</div></main>");
