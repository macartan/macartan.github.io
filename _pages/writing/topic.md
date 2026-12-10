---
layout: page
permalink: /writing/by_topic/
title: topics
description:
nav: false
nav_order: 1
topics:
  - label: Development
    key: development
  - label: Methods
    key: methods
  - label: Formal theory
    key: theory
  - label: Experimental studies
    key: experimental
  - label: Health
    key: health
  - label: Political violence
    key: violence
  - label: Political connections
    key: political connections
  - label: Identity politics
    key: identity politics
---

<a name="top"></a>

<div class="box-row">
{% for t in page.topics %}
  <a class="box box-link" href="#{{ t.key | slugify }}">
    <h3>{{ t.label }}</h3>
    <p>→ Papers</p>
  </a>
{% endfor %}
</div>

<div class="publications">

{%- for t in page.topics %}
  <h1 class="key" id="{{ t.key | slugify }}">{{ t.label }}</h1>
  {% bibliography -f papers -q @*[keywords~={{ t.key }}]* %}
<a href="#top">Back to top of page</a>
{% endfor %}

</div>
