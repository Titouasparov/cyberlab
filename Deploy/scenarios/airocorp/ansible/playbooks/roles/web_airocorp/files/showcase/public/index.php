<?php
require __DIR__ . '/../lib/app.php';

$news = '';
foreach (db()->query('SELECT TOP 3 title, published, body FROM site_news ORDER BY published DESC') as $n) {
    $news .= '<div class="card"><h3>' . h($n['title']) . '</h3><small>' . h($n['published']) . '</small><p>' . h($n['body']) . '</p></div>';
}
page('Home', <<<HTML
<div class="hero"><h2>Keeping the aircraft of Europe in the air</h2>
<p>Maintenance, cabin retrofit and training for airlines since 1998.</p></div>
<main><h2>Latest news</h2><div class="cards">{$news}</div></main>
HTML);
