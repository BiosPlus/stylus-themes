// Copy-paste this entire snippet into your browser DevTools Console on the target site.
// It extracts color CSS custom properties and the top 25 non-transparent background surfaces,
// then copies a compact JSON snapshot to your clipboard via DevTools' copy().
(() => {
  const COLOR_RE = /#[0-9a-f]{3,8}\b|\b(?:rgba?|hsla?|oklch)\s*\(/i;
  const TRANSPARENT_RE = /^(?:transparent|rgba\(\s*0\s*,\s*0\s*,\s*0\s*,\s*0\s*\))$/i;

  const rootTokens = {};
  const sheetTokens = {};

  // 1. Collect computed custom properties from :root
  const rootStyle = getComputedStyle(document.documentElement);
  for (let i = 0; i < rootStyle.length; i++) {
    const prop = rootStyle[i];
    if (!prop.startsWith('--')) continue;
    const val = rootStyle.getPropertyValue(prop).trim();
    if (val && COLOR_RE.test(val)) {
      rootTokens[prop] = val;
    }
  }

  // 2. Collect declared custom properties from accessible stylesheets
  const collectRules = (rules) => {
    for (const rule of rules) {
      if (rule.cssRules && rule.cssRules.length) {
        collectRules(rule.cssRules);
        continue;
      }
      if (!rule.style || !rule.selectorText) continue;
      for (let i = 0; i < rule.style.length; i++) {
        const prop = rule.style[i];
        if (!prop.startsWith('--')) continue;
        const val = rule.style.getPropertyValue(prop).trim();
        if (!val || !COLOR_RE.test(val)) continue;
        const selector = rule.selectorText.trim();
        if (!sheetTokens[selector]) sheetTokens[selector] = {};
        sheetTokens[selector][prop] = val;
      }
    }
  };

  for (const sheet of document.styleSheets) {
    try {
      if (sheet.cssRules) collectRules(sheet.cssRules);
    } catch {
      // Cross-origin stylesheet; skip silently
    }
  }

  // 3. Collect top 25 non-transparent background surfaces
  const describeElement = (el) => {
    const tag = el.tagName.toLowerCase();
    const id = el.id && !/\d{4,}/.test(el.id) ? `#${el.id}` : '';
    const role = el.getAttribute('role') ? `[role="${el.getAttribute('role')}"]` : '';
    const dataAttrs = Array.from(el.attributes)
      .filter((a) => a.name.startsWith('data-') && a.value && a.value.length <= 24)
      .slice(0, 2)
      .map((a) => `[${a.name}="${a.value}"]`)
      .join('');
    return `${tag}${id}${role}${dataAttrs}` || tag;
  };

  const surfaceMap = new Map();
  const elements = document.querySelectorAll('*');

  for (const el of elements) {
    const cs = getComputedStyle(el);
    if (cs.display === 'none' || cs.visibility === 'hidden') continue;

    const bg = cs.backgroundColor;
    if (!bg || TRANSPARENT_RE.test(bg)) continue;

    const rect = el.getBoundingClientRect();
    const area = Math.round(rect.width * rect.height);
    if (area <= 0) continue;

    const key = `${bg}|${cs.color}`;
    let entry = surfaceMap.get(key);
    if (!entry) {
      entry = {
        background: bg,
        color: cs.color,
        borderColor: cs.borderTopWidth !== '0px' ? cs.borderTopColor : null,
        count: 0,
        maxArea: 0,
        totalArea: 0,
        samples: new Set(),
      };
      surfaceMap.set(key, entry);
    }

    entry.count += 1;
    entry.totalArea += area;
    if (area > entry.maxArea) entry.maxArea = area;
    if (entry.samples.size < 4) {
      entry.samples.add(describeElement(el));
    }
  }

  const topSurfaces = Array.from(surfaceMap.values())
    .sort((a, b) => b.totalArea - a.totalArea)
    .slice(0, 25)
    .map((s) => ({
      background: s.background,
      color: s.color,
      ...(s.borderColor ? { borderColor: s.borderColor } : {}),
      count: s.count,
      maxArea: s.maxArea,
      samples: Array.from(s.samples),
    }));

  const htmlAttrs = {};
  for (const attr of document.documentElement.attributes) {
    if (attr.name === 'class' || attr.name.startsWith('data-')) {
      htmlAttrs[attr.name] = attr.value;
    }
  }

  const snapshot = {
    host: location.hostname,
    url: location.href,
    colorScheme: rootStyle.colorScheme || null,
    htmlAttributes: htmlAttrs,
    rootTokens,
    sheetTokens,
    topSurfaces,
  };

  const json = JSON.stringify(snapshot, null, 2);

  if (typeof copy === 'function') {
    copy(json);
    console.log(
      `[OLED extract-tokens] Copied snapshot for ${snapshot.host} ` +
        `(${Object.keys(rootTokens).length} :root tokens, ${topSurfaces.length} surfaces).`
    );
  } else {
    console.log('[OLED extract-tokens] DevTools copy() unavailable; printing JSON:');
    console.log(json);
  }

  return snapshot;
})();
