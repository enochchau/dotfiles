# Page skeleton

Structure only. Styling, tokens, title rules, and dark mode come from `artifact-design` and the Artifact tool's contract. Replace every `{{PLACEHOLDER}}` with a literal value and delete the parts a section does not use.

Contents: page, anchors, section templates, syntax highlighting.

## Page

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{TWO_TO_FOUR_WORD_NAME}}</title>
<style>
/* tokens and layout per artifact-design, plus the syntax tokens below */
/* data-model card nested under its abstraction; --border is whatever border token the page defines */
.dm { margin-block: 1rem; padding-left: 1rem; border-left: 2px solid var(--border); }
.table-scroll { overflow-x: auto; }
@media (max-width: 480px) { .dm { padding-left: 0.5rem; } }
</style>
</head>
<body>
<header>
  <h1>{{PR_TITLE}}</h1>
  <p>
    <a href="{{PR_URL}}">{{OWNER}}/{{REPO}}#{{PR_NUMBER}}</a>
    · layer {{K}} of {{M}}
    · base <a href="{{BASE_COMMIT_URL}}"><code>{{BASE_SHA_7}}</code></a>
    → head <a href="{{HEAD_COMMIT_URL}}"><code>{{HEAD_SHA_7}}</code></a>
    · built {{DATE}}
  </p>
  <p>{{TWO_SENTENCES_ON_WHAT_THE_CHANGE_DOES}}</p>
  <section id="not-verified">
    <h2>Not verified</h2>
    <ul><li>{{ITEM}}: {{WHY}}</li></ul>
  </section>
</header>
<nav>
  <a href="#walkthrough">Walkthrough</a>
  <a href="#abstractions">Abstractions</a>
  <a href="#data-models">Data models</a>
  <a href="#diagrams">Diagrams</a>
  <a href="#code">Code by group</a>
</nav>
<main>
  <!-- the five sections below, in this order -->
</main>
<!-- highlighting script, last -->
</body>
</html>
```

## Anchors

One slug per item, reused in every id that refers to it, so links between sections never need a lookup:

| Id | Element |
| --- | --- |
| `abs-<slug>` | abstraction card, section 2 |
| `dm-<slug>` | data-model card, nested in its owner's card or under "No owner in this diff" |
| `dmi-<slug>` | data-model index row, section 3 |
| `code-abs-<slug>`, `code-dm-<slug>` | code group, section 5 |

## Section templates

### 1. Walkthrough

Screenshot flow:

```html
<section id="walkthrough">
  <h2>1. Walkthrough</h2>
  <article id="flow-{{SLUG}}">
    <h3>{{FLOW_NAME}}</h3>
    <ol>
      <li>
        <figure>
          <img src="shots/01-{{SLUG}}-{{STEP}}.png" alt="{{WHAT_IS_ON_SCREEN}}" width="{{W}}" height="{{H}}">
          <figcaption>{{WHAT_THE_USER_DID_AND_SEES}}</figcaption>
        </figure>
      </li>
    </ol>
  </article>
</section>
```

Trace flow, for no UI:

```html
<article id="flow-{{SLUG}}">
  <h3>{{FLOW_NAME}}</h3>
  <p>This change has no UI, so there is nothing to screenshot. Trace from <code>{{COMMAND}}</code>.</p>
  <ol>
    <li>
      <p>{{STEP_CAPTION}}</p>
      <pre><code class="language-json">{{TRIMMED_REAL_OUTPUT}}</code></pre>
    </li>
  </ol>
</article>
```

### 2. Abstractions

```html
<section id="abstractions">
  <h2>2. Abstractions</h2>
  <h3>New</h3>
  <article id="abs-{{SLUG}}">
    <h4><code>{{NAME}}</code></h4>
    <dl>
      <dt>Defined</dt><dd><a href="{{BLOB_URL}}#L{{LINE}}"><code>{{PATH}}:{{LINE}}</code></a></dd>
      <dt>For</dt><dd>{{ONE_OR_TWO_SENTENCES}}</dd>
      <dt>Consumers</dt>
      <dd><ul><li><a href="{{BLOB_URL}}#L{{LINE}}"><code>{{PATH}}:{{LINE}}</code></a> {{WHAT_IT_DOES_WITH_IT}}</li></ul></dd>
      <dt>Data models</dt>
      <dd><ul>
        <li>Owns <a href="#dm-{{DM_SLUG}}"><code>{{TABLE}}</code></a>, below</li>
        <li>{{WRITES_READS_OR_MIGRATES}} <a href="#dm-{{OTHER_DM_SLUG}}"><code>{{OTHER_TABLE}}</code></a>, owned by <a href="#abs-{{OWNER_SLUG}}"><code>{{OWNER_NAME}}</code></a></li>
      </ul></dd>
      <!-- touches none: <dd>No persisted state.</dd>. No data models on the page: drop the row. -->
      <dt>Code</dt><dd><a href="#code-abs-{{SLUG}}">Changed code</a></dd>
      <!-- Code row only when the abstraction has a group in section 5 -->
    </dl>
    <pre><code class="language-{{LANG}}">{{SIGNATURE_OR_TYPE}}</code></pre>
    <!-- one data-model card per table it owns, template in section 3, heading h5 -->
  </article>
  <h3>Extended</h3>
  <!-- same shape, plus <dt>Added</dt><dd>{{WHAT_WAS_ADDED}}</dd> -->
  <h3>Used</h3>
  <!-- same shape, without the code block unless the shape matters -->
</section>
```

### 3. Data models

The data-model card. It goes inside its owner's abstraction card, after the signature block, or under "No owner in this diff" below. Its heading is `h5` when nested and `h4` when unowned.

```html
<article class="dm" id="dm-{{SLUG}}">
  <h5><code>{{SCHEMA}}.{{TABLE}}</code> ({{NEW_OR_CHANGED}})</h5>
  <p>Migration: <a href="{{BLOB_URL}}"><code>{{MIGRATION_PATH}}</code></a></p>
  <div class="table-scroll"><table>
    <thead><tr><th>Column</th><th>Type</th><th>Nullable</th><th>Default</th><th>Change</th></tr></thead>
    <tbody><tr><td><code>{{COLUMN}}</code></td><td><code>{{TYPE}}</code></td><td>{{YES_NO}}</td><td><code>{{DEFAULT}}</code></td><td>{{ADDED_CHANGED_DROPPED}}</td></tr></tbody>
  </table></div>
  <p>Indexes and constraints: {{LIST}}</p>
  <p>Shape of <code>{{JSONB_COLUMN}}</code>, from <a href="{{BLOB_URL}}#L{{LINE}}"><code>{{PATH}}:{{LINE}}</code></a>:</p>
  <pre><code class="language-ts">{{TYPE_OR_VALIDATOR}}</code></pre>
  <dl>
    <dt>Written by</dt><dd><a href="#abs-{{SLUG}}"><code>{{NAME}}</code></a> or <a href="{{BLOB_URL}}#L{{LINE}}"><code>{{PATH}}:{{LINE}}</code></a></dd>
    <dt>Read by</dt><dd><a href="#abs-{{SLUG}}"><code>{{NAME}}</code></a> or <a href="{{BLOB_URL}}#L{{LINE}}"><code>{{PATH}}:{{LINE}}</code></a></dd>
    <dt>Code</dt><dd><a href="#code-dm-{{SLUG}}">Changed code</a></dd>
  </dl>
</article>
```

The section itself is the index, then any unowned cards:

```html
<section id="data-models">
  <h2>3. Data models</h2>
  <p>Each data model is shown in full under the abstraction that writes it. This is the database-first index.</p>
  <div class="table-scroll"><table>
    <thead><tr><th>Data model</th><th>Change</th><th>Owner</th><th>Also touched by</th><th>Code</th></tr></thead>
    <tbody>
      <tr id="dmi-{{SLUG}}">
        <td><a href="#dm-{{SLUG}}"><code>{{TABLE}}</code></a></td>
        <td>{{NEW_OR_CHANGED}}</td>
        <td><a href="#abs-{{OWNER_SLUG}}"><code>{{OWNER_NAME}}</code></a></td><!-- or: No owner in this diff -->
        <td><a href="#abs-{{OTHER_SLUG}}"><code>{{OTHER_NAME}}</code></a> {{WRITES_READS_OR_MIGRATES}}</td><!-- or: None -->
        <td><a href="#code-dm-{{SLUG}}">Changed code</a></td>
      </tr>
    </tbody>
  </table></div>
  <h3>No owner in this diff</h3>
  <p>No abstraction in section 2 writes these.</p>
  <!-- full data-model cards, heading h4. Drop this part when every data model has an owner. -->
</section>
```

### 4. Diagrams

```html
<section id="diagrams">
  <h2>4. Diagrams</h2>
  <figure id="dia-{{SLUG}}">
    <svg viewBox="0 0 {{W}} {{H}}" role="img" aria-label="{{WHAT_IT_SHOWS}}"><!-- per artifact-diagramming --></svg>
    <figcaption>{{WHAT_IT_SHOWS}}. Models <a href="{{BLOB_URL}}#L{{START}}-L{{END}}"><code>{{PATH}}</code></a>.</figcaption>
  </figure>
</section>
```

### 5. Code by group

Every file entry carries `data-path` with the repo-relative path exactly as `git diff --name-only` prints it. The coverage check in SKILL.md section 7 reads it.

```html
<section id="code">
  <h2>5. Code by group</h2>
  <article id="code-dm-{{SLUG}}">
    <h3><a href="#dm-{{SLUG}}"><code>{{TABLE}}</code></a> · owned by <a href="#abs-{{OWNER_SLUG}}"><code>{{OWNER_NAME}}</code></a></h3>
    <!-- unowned: "· no owner in this diff". An abstraction group is the same shape with id="code-abs-{{SLUG}}" and its heading linking #abs-{{SLUG}}. -->
    <ul>
      <li data-path="{{PATH}}">
        <a href="https://github.com/{{OWNER}}/{{REPO}}/blob/{{HEAD_SHA}}/{{PATH}}#L{{START}}-L{{END}}"><code>{{PATH}}:{{START}}-{{END}}</code></a>
        {{WHAT_THIS_RANGE_DOES}}
      </li>
    </ul>
  </article>
  <article>
    <h3>Other changes</h3>
    <ul><li data-path="{{PATH}}"><a href="{{BLOB_URL}}"><code>{{PATH}}</code></a> {{NOTE}}</li></ul>
  </article>
</section>
```

## Syntax highlighting

Artifact pages can't link a highlight.js theme stylesheet, so color the tokens yourself. Tag each block `<pre><code class="language-…">`.

Define the `--syntax-*` tokens on `:root` and again in both dark-mode blocks the Artifact contract requires. Pick colors per `artifact-design` and check 4.5:1 contrast against the code background in both themes.

```css
.hljs-comment, .hljs-quote { color: var(--syntax-comment); }
.hljs-keyword, .hljs-selector-tag { color: var(--syntax-keyword); }
.hljs-string, .hljs-regexp { color: var(--syntax-string); }
.hljs-type, .hljs-built_in { color: var(--syntax-type); }
.hljs-title, .hljs-function { color: var(--syntax-title); }
.hljs-number, .hljs-literal { color: var(--syntax-number); }
```

At the end of `<body>`, guarded so the page still renders if the script fails to load:

```html
<script src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.11.1/highlight.min.js"></script>
<script>if (window.hljs) { hljs.configure({ ignoreUnescapedHTML: true }); hljs.highlightAll(); }</script>
```
