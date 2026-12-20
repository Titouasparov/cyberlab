<?php
require __DIR__ . '/../lib/app.php';

page('Team', <<<HTML
<main><h2>Our team</h2><div class="cards">
<div class="card"><h3>Claire Dumont</h3><p>Chief Executive Officer</p></div>
<div class="card"><h3>Hugo Laurent</h3><p>Head of Maintenance, Repair &amp; Overhaul</p></div>
<div class="card"><h3>Sofia Marchetti</h3><p>Cabin Retrofit Program Manager</p></div>
<div class="card"><h3>Matthew Collins</h3><p>Webmaster - deploys and maintains this site<br>matthew@airocorp.local</p></div>
</div></main>
HTML);
