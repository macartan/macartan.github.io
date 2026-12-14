---
layout: page
permalink: /writing/live_projects/
title: live projects
description: ongoing research projects
nav: false
nav_order: 5
---

Ongoing and recent field and cumulation projects. Published papers linked from these studies appear under [articles](/writing/articles/) and related writing pages (with Code / PAP / Aux / Brief where available).

<div class="publications">
<ol class="bibliography">
{% assign projects = site.data.live_projects | sort: "importance" %}
{% for project in projects %}
<li>
  <div class="row">
    <div class="col-sm-2 abbr">
      <abbr class="badge">Project</abbr>
    </div>
    <div class="col-sm-8">
      <div class="title">{{ project.title }}</div>
      {% if project.collaborators %}
      <div class="author">{{ project.collaborators }}</div>
      {% endif %}
      <div class="links">
        {% if project.abstract %}
        <a class="abstract btn btn-sm z-depth-0" role="button">Abs</a>
        {% endif %}
        {% if project.pap %}
        <a href="{{ project.pap }}" class="btn btn-sm z-depth-0" role="button">PAP</a>
        {% endif %}
        {% if project.report %}
        <a href="{{ project.report | relative_url }}" class="btn btn-sm z-depth-0" role="button">Report</a>
        {% endif %}
        {% if project.website %}
        <a href="{{ project.website }}" class="btn btn-sm z-depth-0" role="button">Website</a>
        {% endif %}
        {% if project.challenge %}
        <a href="{{ project.challenge }}" class="btn btn-sm z-depth-0" role="button">Challenge</a>
        {% endif %}
        {% if project.code %}
        <a href="{{ project.code }}" class="btn btn-sm z-depth-0" role="button">Code</a>
        {% endif %}
      </div>
      {% if project.abstract %}
      <div class="abstract hidden">
        <p>{{ project.abstract }}</p>
      </div>
      {% endif %}
    </div>
  </div>
</li>
{% endfor %}
</ol>
</div>

### Related archival project pages

* [Sierra Leone ex-combatants survey](/projects/sierra-leone-excombatants/) (instruments, data, report; linked as Aux from related publications)
* [Political Games](/projects/political_games/) (book companion materials; hop package)
