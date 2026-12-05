import './foliate/view.js'
import { Overlayer } from './foliate/overlayer.js'

const view = document.getElementById('view')

const post = (name, payload) => {
    const bridge = window.flutter_inappwebview
    if (bridge) bridge.callHandler(name, payload ?? {})
}

const FONT_FAMILIES = {
    literata: `'Literata', Georgia, serif`,
    inter: `'Inter', system-ui, sans-serif`,
    system: `Georgia, 'Times New Roman', serif`,
}

// sections render inside separate blob: iframe documents, which do not
// inherit @font-face rules from the host document, so the faces must be
// part of the CSS injected into the book itself
const fontUrl = name => new URL(`/fonts/${name}`, location.href).href
const FONT_FACE_CSS = `
    @font-face {
        font-family: 'Literata';
        src: url('${fontUrl('Literata-Variable.ttf')}') format('truetype');
        font-weight: 100 900;
    }
    @font-face {
        font-family: 'Literata';
        src: url('${fontUrl('Literata-Italic-Variable.ttf')}') format('truetype');
        font-weight: 100 900;
        font-style: italic;
    }
    @font-face {
        font-family: 'Inter';
        src: url('${fontUrl('Inter-Variable.ttf')}') format('truetype');
        font-weight: 100 900;
    }
    @font-face {
        font-family: 'Inter';
        src: url('${fontUrl('Inter-Italic-Variable.ttf')}') format('truetype');
        font-weight: 100 900;
        font-style: italic;
    }
`

let styleConfig = {
    fontSize: 18,
    fontFamily: 'literata',
    lineHeight: 1.7,
    themeKind: 'light',
    readingMode: 'pages',
    background: '#F7ECE8',
    text: '#2E2023',
}

const buildCSS = cfg => `
    ${FONT_FACE_CSS}
    @namespace epub "http://www.idpf.org/2007/ops";
    ::selection {
        background: ${primaryRgba(cfg, cfg.themeKind === 'dark' ? .34 : .28)} !important;
        color: inherit !important;
    }
    html {
        font-size: ${cfg.fontSize}px !important;
        background: ${cfg.background} !important;
    }
    body {
        background: ${cfg.background} !important;
        color: ${cfg.text} !important;
        font-family: ${FONT_FAMILIES[cfg.fontFamily] ?? FONT_FAMILIES.literata} !important;
        /* A section swap is a document replacement, not a scroll continuation:
           the brief fade masks the visual snap of the fresh chapter being
           painted. It runs once per document load, so reading within the
           section is unaffected. */
        animation: moodSectionFadeIn .16s ease-out;
    }
    @keyframes moodSectionFadeIn {
        from { opacity: 0 }
        to { opacity: 1 }
    }
    p, li, blockquote, dd, td, div, span {
        line-height: ${cfg.lineHeight} !important;
        color: ${cfg.text} !important;
    }
    em, strong, b, i, u, s, q, cite, code, small, sub, sup, abbr, mark, font, ins, del, dfn, var, kbd, samp, big, center {
        color: ${cfg.text} !important;
    }
    p, li, blockquote, dd {
        hanging-punctuation: allow-end last;
        widows: 2;
    }
    h1, h2, h3, h4, h5, h6 {
        color: ${cfg.text} !important;
        font-family: ${FONT_FAMILIES[cfg.fontFamily] ?? FONT_FAMILIES.literata} !important;
    }
    a:link, a:visited {
        color: ${cfg.text} !important;
    }
    pre {
        white-space: pre-wrap !important;
    }
    img {
        max-width: 100% !important;
        max-height: 100% !important;
    }
    ${cfg.themeKind === 'dark' ? `
    /* Dark reader themes: transparent line art vanishes against the dark
       canvas and dark-toned photos bleed into it. Standalone illustrations
       (an image that is the sole content of its block, which is how FB2 and
       most EPUB figures are emitted) get a warm light matte plate: backing
       shows through transparency, and the padding frames opaque photos so
       their edges read against the dark background. Inline images inside
       text flow — drop caps, inline ornaments — are deliberately untouched. */
    :is(p, div, figure, section) > img:only-child,
    :is(p, div, figure, section) > a:only-child > img:only-child,
    :is(p, div, figure, section) > svg:only-child,
    figure img {
        background: #FAF6F2;
        padding: 6px;
        border-radius: 6px;
    }` : ''}
`

const applyStyle = ({ relayout = true } = {}) => {
    document.body.style.background = styleConfig.background
    document.documentElement.style.setProperty('--mood-bg', styleConfig.background)
    const renderer = view.renderer
    if (renderer) {
        // Reader chrome is an overlay and must not resize or reflow the
        // document when it appears. Keep the compact vertical inset constant
        // in both immersive and visible-chrome states.
        renderer.setAttribute('margin', '28px')
        renderer.setAttribute('flow',
            styleConfig.readingMode === 'scroll' ? 'scrolled' : 'paginated')
        if (renderer.setStyles) renderer.setStyles(buildCSS(styleConfig))
        // Re-pagination re-lays the section out and the text visibly jumps
        // to the anchor. A pure color swap changes no geometry, so the live
        // documents are only restyled in place and the reading position is
        // pixel-stable.
        if (relayout && renderer.render) renderer.render()
    }
}

let selectionActive = false
let activeSelectionDocument = null

const handleTap = (x, target) => {
    if (target && target.closest && target.closest('a')) return
    // while text is selected a tap must not flip pages or toggle bars:
    // the tap exists to collapse the selection
    if (selectionActive) return
    if (styleConfig.readingMode === 'scroll') {
        // Continuous scrolling has no page edge to turn. Keep side taps inert
        // so accidental touches do not jump through the document.
        if (x >= 0.3 && x <= 0.7) post('tapCenter')
        return
    }
    if (x < 0.3) view.goLeft()
    else if (x > 0.7) view.goRight()
    else post('tapCenter')
}

const setupTapZones = doc => {
    doc.addEventListener('click', e => {
        // in paginated mode the iframe document is as wide as the whole
        // section, so clientX is meaningless for screen zones; the frame
        // element rect already includes the container scroll offset, which
        // maps the click back into host viewport coordinates
        const frame = doc.defaultView.frameElement
        const rect = frame?.getBoundingClientRect()
        const hostX = (rect?.left ?? 0) + e.clientX
        // the overlayer svg is pointer-events: none, so a tap on a highlight
        // reaches this listener first; defer the zone handling to the next
        // tick, by which time the overlayer hit test has already run
        setTimeout(() => {
            if (Date.now() - lastHighlightTapAt < 60) return
            handleTap(hostX / (view.clientWidth || 1), e.target)
        }, 0)
    }, true)
}

const selectionText = sel => (sel?.toString() ?? '').trim()

// Range rects are measured inside the section iframe. The paginator scrolls
// the iframe element itself, so adding the frame's host rect converts them
// into the same host viewport coordinate space used by the Flutter overlay.
const hostSelectionRect = (doc, range) => {
    const rect = range.getBoundingClientRect()
    if (!rect || rect.width <= 0 || rect.height <= 0) return null
    const frame = doc.defaultView?.frameElement
    const frameRect = frame?.getBoundingClientRect()
    const dx = frameRect?.left ?? 0
    const dy = frameRect?.top ?? 0
    return {
        left: dx + rect.left,
        top: dy + rect.top,
        right: dx + rect.right,
        bottom: dy + rect.bottom,
    }
}

const setupSelection = (doc, index) => {
    let timer = null
    doc.addEventListener('selectionchange', () => {
        clearTimeout(timer)
        timer = setTimeout(() => {
            const sel = doc.defaultView.getSelection()
            const text = selectionText(sel)
            if (!sel || sel.isCollapsed || !text) {
                if (selectionActive) {
                    selectionActive = false
                    activeSelectionDocument = null
                    post('selectionCleared')
                }
                return
            }
            selectionActive = true
            activeSelectionDocument = doc
            try {
                const range = sel.getRangeAt(0)
                const progress = view.getProgressOf(index, range)
                const tocItem = progress?.tocItem
                post('selection', {
                    cfi: view.getCFI(index, range) ?? '',
                    text,
                    chapterIndex: index,
                    chapterTitle: (tocItem?.label ?? '').trim(),
                    tocItemId: typeof tocItem?.id === 'number' ? tocItem.id : null,
                    rect: hostSelectionRect(doc, range),
                })
            } catch (error) {
                post('selectionCleared')
            }
        }, 150)
    })
}

view.addEventListener('load', e => {
    setupTapZones(e.detail.doc)
    setupSelection(e.detail.doc, e.detail.index)
})

// clicks in the margins around the iframe never reach the section document,
// so the host element covers those strips
view.addEventListener('click', e => {
    handleTap(e.clientX / (view.clientWidth || 1), e.target)
})

// Real screen counts measured for the sections rendered so far this session.
// The bytes-per-screen ratio is averaged across all measured sections instead
// of being derived from the current section alone: chapter content varies
// (image-heavy vs dense text vs sparse title pages), so a per-chapter ratio
// made the total page estimate jump around as the reader moved through the
// book. Persisted measurements also pin down the sections already visited,
// so the total converges as the reader progresses.
const measuredSectionPages = new Map()

const estimatePages = index => {
    const r = view.renderer
    const sections = view.book?.sections ?? []
    const current = sections[index]
    if (!r || !current || !sections.length) return null
    // In scrolled mode the layout has no padding pages, so the screen count
    // is the exact fractional content-to-viewport ratio. In paginated mode
    // the two synthetic margin pages must be subtracted. Applying the
    // paginated -2 correction in scrolled mode undercounted every section
    // and inflated the ratio, which was most of the estimate's noise.
    const scrolled = !!r.scrolled
    const contentPages = scrolled
        ? Math.max(0.5, (r.viewSize || 0) / (r.size || 1))
        : Math.max(1, (r.pages || 2) - 2)
    if (!isFinite(contentPages) || contentPages <= 0) return null
    if ((current.size || 0) > 0) {
        measuredSectionPages.set(index, { size: current.size, pages: contentPages })
    }
    let measuredBytes = 0
    let measuredPages = 0
    for (const entry of measuredSectionPages.values()) {
        measuredBytes += entry.size
        measuredPages += entry.pages
    }
    const ratio = measuredBytes > 0 && measuredPages > 0
        ? measuredBytes / measuredPages
        : current.size / contentPages
    if (!ratio || !isFinite(ratio)) return null
    const counts = sections.map((section, i) => {
        if (section.linear === 'no') return 0
        const measured = measuredSectionPages.get(i)
        if (measured) return measured.pages
        return Math.max(1, Math.round((section.size || 0) / ratio))
    })
    const currentCount = counts[index] || contentPages
    const pageInSection = Math.min(
        Math.max(1, r.page || 1),
        Math.max(1, Math.ceil(currentCount)),
    )
    let total = 0
    let before = 0
    for (const [i, count] of counts.entries()) {
        if (i < index) before += count
        total += count
    }
    const page = Math.round(before + Math.min(pageInSection, currentCount))
    return {
        page: Math.max(1, page),
        totalPages: Math.max(1, Math.round(total)),
        chapterPage: pageInSection,
        chapterTotalPages: Math.max(1, Math.round(contentPages)),
    }
}

view.addEventListener('relocate', e => {
    const d = e.detail
    const index = d.section?.current ?? 0
    const estimate = estimatePages(index)
    post('relocate', {
        cfi: d.cfi ?? '',
        fraction: typeof d.fraction === 'number' ? d.fraction : 0,
        chapterIndex: index,
        chapterCount: d.section?.total ?? 0,
        chapterTitle: d.tocItem?.label ?? '',
        tocItemId: typeof d.tocItem?.id === 'number' ? d.tocItem.id : null,
        page: estimate?.page ?? (d.location?.current ?? 0) + 1,
        totalPages: estimate?.totalPages ?? d.location?.total ?? 0,
        chapterPage: estimate?.chapterPage,
        chapterTotalPages: estimate?.chapterTotalPages,
    })
    // A goTo() into another section can leave the freshly attached SVG without
    // bookmark annotations. Repaint after the navigation task has settled;
    // entries for other sections simply no-op inside foliate.
    scheduleHighlightRedraw()
})

const flattenToc = items => {
    const out = []
    const walk = (list, depth) => {
        for (const item of list ?? []) {
            // TOCProgress assigns pre-order ids in-place while foliate opens
            // the book. The out.length fallback is the same pre-order sequence
            // for engines/books where that mutation is absent.
            const id = typeof item.id === 'number' ? item.id : out.length
            out.push({ id, label: (item.label ?? '').trim(), href: item.href ?? '', depth })
            if (item.subitems) walk(item.subitems, depth + 1)
        }
    }
    walk(items, 0)
    return out
}

// cfi -> { id, color }. `color` is the nullable persisted bookmark value;
// null/undefined means the default black highlight.
let highlightValues = new Map()

const CLASSIC_BOOKMARK_COLOR = '#292421'

const normalizeHexColor = value => {
    if (typeof value !== 'string') return null
    const hex = value.trim().replace(/^#/, '')
    if (!/^[0-9a-fA-F]{6}$/.test(hex)) return null
    return '#' + hex.toUpperCase()
}

// The color stored on the bookmark is displayed exactly as selected.
// Flutter retires removed legacy colors before pushing highlights here.
const bookmarkHighlightColor = color => {
    const canonical = normalizeHexColor(color) ?? CLASSIC_BOOKMARK_COLOR
    const dark = styleConfig.themeKind === 'dark'
    const hex = canonical.slice(1)
    const r = parseInt(hex.slice(0, 2), 16)
    const g = parseInt(hex.slice(2, 4), 16)
    const b = parseInt(hex.slice(4, 6), 16)
    return `rgba(${r},${g},${b},${dark ? '.35' : '.3'})`
}

// Selection and search accents follow the reader theme's own primary color
// (slate in the plain themes), never a hardcoded wine of the retired
// powder palette.
const primaryRgba = (cfg, alpha) => {
    const hex = (cfg.primary ?? '#2A3947').replace('#', '')
    const r = parseInt(hex.slice(0, 2), 16)
    const g = parseInt(hex.slice(2, 4), 16)
    const b = parseInt(hex.slice(4, 6), 16)
    return `rgba(${r},${g},${b},${alpha})`
}

const searchHighlightColors = () => styleConfig.themeKind === 'dark'
    ? { fill: primaryRgba(styleConfig, .20), line: primaryRgba(styleConfig, .9) }
    : { fill: primaryRgba(styleConfig, .24), line: primaryRgba(styleConfig, .72) }

// Search marks are intentionally unlike bookmark highlights: a light warm
// fill plus a thin underline instead of the heavier wine bookmark wash.
const drawSearchHighlight = rects => {
    const svg = 'http://www.w3.org/2000/svg'
    const group = document.createElementNS(svg, 'g')
    const colors = searchHighlightColors()
    const fill = Overlayer.highlight(rects, { color: colors.fill })
    fill.style.opacity = '1'
    const line = Overlayer.underline(rects, { color: colors.line, width: 1.6 })
    group.append(fill, line)
    return group
}

// foliate's stock highlight multiplies the fill by an additional opacity
// variable, so draw through it and then neutralize that extra opacity to make
// the requested rgba() value the final visible color. The draw closure captures
// the annotation color; overlayer.redraw() therefore preserves it after
// pagination/layout changes.
const drawBookmarkHighlight = (rects, options = {}, color) => {
    const element = Overlayer.highlight(rects, {
        ...options,
        color: bookmarkHighlightColor(color),
    })
    element.style.opacity = '1'
    return element
}

view.addEventListener('draw-annotation', e => {
    const { draw, annotation } = e.detail
    draw((rects, options) => drawBookmarkHighlight(rects, options, annotation?.color))
})

let lastHighlightTapAt = 0

view.addEventListener('show-annotation', e => {
    const value = e.detail.value ?? ''
    const id = highlightValues.get(value)?.id
    if (id) {
        lastHighlightTapAt = Date.now()
        post('highlightTap', { id })
    }
})

const clearActiveSelection = () => {
    const hadSelection = selectionActive
    try {
        activeSelectionDocument?.defaultView?.getSelection()?.removeAllRanges()
    } catch (error) {}
    activeSelectionDocument = null
    selectionActive = false
    if (hadSelection) post('selectionCleared')
}

let searchToken = null

const redrawHighlights = async () => {
    for (const [cfi, item] of highlightValues.entries()) {
        try {
            await view.addAnnotation({ value: cfi, color: item.color })
        } catch (error) {}
    }
}

let highlightRedrawTimer = null

// create-overlay is emitted while foliate is still in the middle of attaching
// that overlay to the renderer. Deferring one task guarantees the attachment
// is visible to addAnnotation, and coalesces the relocation/create-overlay
// pair produced by a chapter jump into one repaint pass.
const scheduleHighlightRedraw = () => {
    if (highlightRedrawTimer !== null) return
    highlightRedrawTimer = setTimeout(() => {
        highlightRedrawTimer = null
        redrawHighlights()
    }, 0)
}

// foliate creates a fresh SVG overlayer whenever a section is re-rendered.
// Reapply the current bookmark annotations to that overlay; annotations for
// sections that are not currently rendered simply no-op inside foliate.
view.addEventListener('create-overlay', scheduleHighlightRedraw)

const validSectionIndex = index => Number.isInteger(index)
    && index >= 0 && index < (view.book?.sections?.length ?? 0)

// CFIs persisted in bookmarks, search-origin state and reading progress can
// become stale after a book is re-imported or otherwise changed. foliate now
// falls back to the start of a resolved section for stale range endpoints;
// this wrapper covers CFIs whose spine item cannot be resolved at all.
const goToCfiSafely = async cfi => {
    try {
        const resolved = await view.goTo(cfi)
        if (validSectionIndex(resolved?.index)) return true
    } catch (error) {
        console.warn('CFI navigation failed', error)
    }
    console.warn('Unresolvable CFI; opening text start', cfi)
    try {
        await view.goToTextStart()
    } catch (error) {
        console.warn('CFI fallback navigation failed', error)
    }
    return false
}

window.moodReader = {
    async open(options) {
        try {
            const openedAt = performance.now()
            // The ZIP/EPUB/parser modules are needed for every book supported
            // by this bridge. Start fetching and compiling them while the
            // bytes cross the WebView IPC boundary instead of serializing
            // module loading after the fetch has already finished.
            const modulePreload = Promise.all([
                import('./foliate/vendor/zip.js'),
                import('./foliate/vendor/fflate.js'),
                import('./foliate/epub.js'),
                import('./foliate/paginator.js'),
            ])
            modulePreload.catch(() => {})
            const response = await fetch('book')
            if (!response.ok) throw new Error('book fetch failed: ' + response.status)
            const buffer = await response.arrayBuffer()
            const fetchedAt = performance.now()
            if (!buffer.byteLength) throw new Error('book is empty')
            const magic = new Uint8Array(buffer.slice(0, 4))
            if (!(magic[0] === 0x50 && magic[1] === 0x4b))
                throw new Error('not an EPUB zip archive')
            const file = new File([buffer], 'book.epub')
            await view.open(file)
            const bookOpenedAt = performance.now()
            applyStyle()
            const cfi = options?.cfi
            await view.init({ lastLocation: cfi || null, showTextStart: !cfi })
            const firstRenderedAt = performance.now()
            // Highlights can be pushed by Flutter before the book has finished
            // opening; the map is already current, so paint it now regardless
            // of that race.
            await redrawHighlights()
            const metadata = view.book?.metadata ?? {}
            const formatName = x => {
                if (!x) return ''
                if (typeof x === 'string') return x
                const name = x.name ?? x
                if (typeof name === 'string') return name
                if (name && typeof name === 'object') {
                    const keys = Object.keys(name)
                    return keys.length ? name[keys[0]] : ''
                }
                return ''
            }
            const authorList = Array.isArray(metadata.author)
                ? metadata.author.map(formatName).filter(Boolean).join(', ')
                : formatName(metadata.author)
            const formatTitle = x => {
                if (typeof x === 'string') return x
                if (x && typeof x === 'object') {
                    const keys = Object.keys(x)
                    return keys.length ? x[keys[0]] : ''
                }
                return ''
            }
            post('ready', {
                title: formatTitle(metadata.title) ?? '',
                author: authorList,
                sectionCount: view.book?.sections?.length ?? 0,
                toc: flattenToc(view.book?.toc),
                timing: {
                    bytes: buffer.byteLength,
                    fetchMs: Math.round(fetchedAt - openedAt),
                    bookOpenMs: Math.round(bookOpenedAt - fetchedAt),
                    firstRenderMs: Math.round(firstRenderedAt - bookOpenedAt),
                    totalMs: Math.round(firstRenderedAt - openedAt),
                },
            })
        } catch (error) {
            post('error', { message: String(error?.message ?? error) })
        }
    },
    next() { return view.next() },
    prev() { return view.prev() },
    goToCfi(cfi) { return goToCfiSafely(cfi) },
    goToHref(href) { return view.goTo(href) },
    goToFraction(fraction) { return view.goToFraction(fraction) },
    setStyle(config) {
        const previousThemeKind = styleConfig.themeKind
        const previous = styleConfig
        styleConfig = { ...styleConfig, ...(config ?? {}) }
        // Screen counts were measured under the previous layout. Font metrics
        // or the reading mode change every section's pagination, so the
        // accumulated measurements must not mix into the estimate ratio.
        if (previous.fontSize !== styleConfig.fontSize
            || previous.lineHeight !== styleConfig.lineHeight
            || previous.fontFamily !== styleConfig.fontFamily
            || previous.readingMode !== styleConfig.readingMode) {
            measuredSectionPages.clear()
        }
        const layoutChanged = previous.fontSize !== styleConfig.fontSize
            || previous.lineHeight !== styleConfig.lineHeight
            || previous.fontFamily !== styleConfig.fontFamily
            || previous.readingMode !== styleConfig.readingMode
        applyStyle({ relayout: layoutChanged })
        if (previousThemeKind !== styleConfig.themeKind) redrawHighlights()
    },
    async setHighlights(list) {
        const next = new Map()
        for (const item of list ?? []) {
            if (!item?.cfi || !item?.id) continue
            next.set(item.cfi, { id: item.id, color: item.color ?? null })
        }
        for (const cfi of highlightValues.keys()) {
            if (!next.has(cfi)) {
                try { await view.deleteAnnotation({ value: cfi }) } catch (error) {}
            }
        }
        highlightValues = next
        // addAnnotation removes an existing value before drawing it, so this
        // is also the update path when only the color changed.
        await redrawHighlights()
    },
    async removeHighlight(cfi) {
        if (!cfi) return
        highlightValues.delete(cfi)
        try { await view.deleteAnnotation({ value: cfi }) } catch (error) {}
    },
    clearSelection() {
        clearActiveSelection()
    },
    async search(query) {
        if (searchToken) searchToken.cancelled = true
        const token = { cancelled: false }
        searchToken = token
        const MAX_RESULTS = 300
        try {
            let count = 0
            let capped = false
            for await (const result of view.search({
                query,
                draw: drawSearchHighlight,
            })) {
                if (token.cancelled) break
                if (!result.subitems) continue
                const items = []
                for (const sub of result.subitems) {
                    if (count >= MAX_RESULTS) { capped = true; break }
                    count++
                    items.push({
                        cfi: sub.cfi ?? '',
                        pre: sub.excerpt?.pre ?? '',
                        match: sub.excerpt?.match ?? '',
                        post: sub.excerpt?.post ?? '',
                    })
                }
                if (items.length) {
                    post('searchResult', {
                        sectionIndex: result.index ?? 0,
                        chapterTitle: (result.label ?? '').trim(),
                        items,
                    })
                }
                if (capped) break
            }
            if (!token.cancelled) {
                post('searchDone', { count, capped: count >= MAX_RESULTS })
            }
        } catch (error) {
            if (!token.cancelled) {
                post('searchDone', { count: 0, capped: false, error: String(error?.message ?? error) })
            }
        }
    },
    cancelSearch() {
        if (searchToken) searchToken.cancelled = true
        searchToken = null
        try { view.clearSearch() } catch (error) {}
    },
    async goToSearchResult(cfi) {
        // foliate already annotates every search hit and re-applies those
        // annotations when a section is rendered; jumping only navigates.
        await goToCfiSafely(cfi)
    },
    async clearSearchHighlight() {
        // Search annotations live in foliate's search registry, not in the
        // bookmark annotation map. Deleting only the last jumped CFI leaves
        // every other hit painted, so close the whole search overlay set.
        try { view.clearSearch() } catch (error) {}
    },
}

post('bridgeReady')
