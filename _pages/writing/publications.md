---
layout: page
permalink: /writing/by_year/
title: all writing
description: Complete chronological list of publications and working papers by Macartan Humphreys, grouped by year.
nav: FALSE
nav_order: 7
---

<!-- Years grouped from papers.bib via jekyll-scholar (no hardcoded year list). -->
<div class="publications">

{% bibliography -f papers --group_by year --group_order descending %}

</div>
