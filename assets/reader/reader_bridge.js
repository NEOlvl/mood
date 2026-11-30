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
    system: `system-ui, sans-serif`,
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
    background: '#F7ECE8',
    text: '#2E2023',
}

const buildCSS = cfg => `
    ${FONT_FACE_CSS}
    @namespace epub "http://www.idpf.org/2007/ops";
    html {
        font-size: ${cfg.fontSize}px !important;
        background: ${cfg.background} !important;
    }
    body {
        background: ${cfg.background} !important;
        color: ${cfg.text} !important;
        font-family: ${FONT_FAMILIES[cfg.fontFamily] ?? FONT_FAMILIES.literata} !important;
    }
    p, li, blockquote, dd, td, div, span {
        line-height: ${cfg.lineHeight} !important;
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
`

const applyStyle = () => {
    document.body.style.background = styleConfig.background
    document.documentElement.style.setProperty('--mood-bg', styleConfig.background)
    const renderer = view.renderer
    if (renderer) {
        renderer.setAttribute('margin', '24px')
        if (renderer.setStyles) renderer.setStyles(buildCSS(styleConfig))
        if (renderer.render) renderer.render()
    }
}

let selectionActive = false

const handleTap = (x, target) => {
    if (target && target.closest && target.closest('a')) return
    // while text is selected a tap must not flip pages or toggle bars:
    // the tap exists to collapse the selection
    if (selectionActive) return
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
                    post('selectionCleared')
                }
                return
            }
            selectionActive = true
            try {
                const range = sel.getRangeAt(0)
                post('selection', {
                    cfi: view.getCFI(index, range) ?? '',
                    text,
                    chapterIndex: index,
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

const estimatePages = index => {
    const r = view.renderer
    const sections = view.book?.sections ?? []
    const current = sections[index]
    if (!r || !current || !sections.length) return null
    const contentPages = Math.max(1, (r.pages || 2) - 2)
    const pageInSection = Math.min(Math.max(1, r.page || 1), contentPages)
    const ratio = current.size / contentPages
    if (!ratio || !isFinite(ratio)) return null
    let total = 0
    let before = 0
    const counts = sections.map(section => {
        const count = Math.max(1, Math.round((section.size || 0) / ratio))
        return count
    })
    for (const [i, count] of counts.entries()) {
        if (i < index) before += count
        total += count
    }
    const page = before + Math.min(pageInSection, counts[index] ?? 1)
    return { page, totalPages: total }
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
        page: estimate?.page ?? (d.location?.current ?? 0) + 1,
        totalPages: estimate?.totalPages ?? d.location?.total ?? 0,
    })
})

const flattenToc = items => {
    const out = []
    const walk = (list, depth) => {
        for (const item of list ?? []) {
            out.push({ label: (item.label ?? '').trim(), href: item.href ?? '', depth })
            if (item.subitems) walk(item.subitems, depth + 1)
        }
    }
    walk(items, 0)
    return out
}

const highlightColors = new Map()
let highlightValues = new Map()

const SEARCH_ANNOTATION_PREFIX = 'foliate-search:'

view.addEventListener('draw-annotation', e => {
    const { draw, annotation } = e.detail
    const value = annotation.value ?? ''
    if (value.startsWith(SEARCH_ANNOTATION_PREFIX)) {
        draw(Overlayer.highlight, { color: '#8F4E55' })
        return
    }
    if (value.startsWith('foliate-search:')) {
        draw(Overlayer.outline, { color: '#8F4E55' })
        return
    }
    const color = highlightColors.get(annotation.value) ?? '#F0CBA0'
    draw(Overlayer.highlight, { color })
})

let lastHighlightTapAt = 0

view.addEventListener('show-annotation', e => {
    const value = e.detail.value ?? ''
    const id = highlightValues.get(value)
    if (id) {
        lastHighlightTapAt = Date.now()
        post('highlightTap', { id })
    }
})

const clearSelectionInFrames = () => {
    for (const frame of document.querySelectorAll('iframe')) {
        try {
            frame.contentWindow?.getSelection()?.removeAllRanges()
        } catch (error) { /* cross-origin frame, nothing to clear */ }
    }
    selectionActive = false
}

let searchToken = null
let lastSearchAnnotation = null

window.moodReader = {
    async open(options) {
        try {
            const response = await fetch('book')
            if (!response.ok) throw new Error('book fetch failed: ' + response.status)
            const buffer = await response.arrayBuffer()
            if (!buffer.byteLength) throw new Error('book is empty')
            const magic = new Uint8Array(buffer.slice(0, 4))
            if (!(magic[0] === 0x50 && magic[1] === 0x4b))
                throw new Error('not an EPUB zip archive')
            const file = new File([buffer], 'book.epub')
            await view.open(file)
            applyStyle()
            const cfi = options?.cfi
            await view.init({ lastLocation: cfi || null, showTextStart: !cfi })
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
            })
        } catch (error) {
            post('error', { message: String(error?.message ?? error) })
        }
    },
    next() { return view.next() },
    prev() { return view.prev() },
    goToCfi(cfi) { return view.goTo(cfi) },
    goToHref(href) { return view.goTo(href) },
    goToFraction(fraction) { return view.goToFraction(fraction) },
    setStyle(config) {
        styleConfig = { ...styleConfig, ...(config ?? {}) }
        applyStyle()
    },
    async setHighlights(list) {
        const next = new Map()
        for (const item of list ?? []) {
            if (!item?.cfi || !item?.id) continue
            next.set(item.cfi, item.id)
            if (item.color) highlightColors.set(item.cfi, item.color)
        }
        for (const cfi of highlightValues.keys()) {
            if (!next.has(cfi)) {
                highlightValues.delete(cfi)
                highlightColors.delete(cfi)
                try { await view.deleteAnnotation({ value: cfi }) } catch (error) {}
            }
        }
        highlightValues = next
        for (const cfi of next.keys()) {
            try { await view.addAnnotation({ value: cfi }) } catch (error) {}
        }
    },
    async removeHighlight(cfi) {
        if (!cfi) return
        highlightValues.delete(cfi)
        highlightColors.delete(cfi)
        try { await view.deleteAnnotation({ value: cfi }) } catch (error) {}
    },
    clearSelection() {
        clearSelectionInFrames()
    },
    async search(query) {
        if (searchToken) searchToken.cancelled = true
        const token = { cancelled: false }
        searchToken = token
        const MAX_RESULTS = 300
        try {
            let count = 0
            let capped = false
            for await (const result of view.search({ query })) {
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
        await view.goTo(cfi)
        try {
            await view.deleteAnnotation({ value: SEARCH_ANNOTATION_PREFIX + cfi })
        } catch (error) {}
        try {
            await view.addAnnotation({ value: SEARCH_ANNOTATION_PREFIX + cfi })
            lastSearchAnnotation = SEARCH_ANNOTATION_PREFIX + cfi
        } catch (error) {}
    },
    async clearSearchHighlight() {
        try {
            if (lastSearchAnnotation) {
                await view.deleteAnnotation({ value: lastSearchAnnotation })
                lastSearchAnnotation = null
            }
        } catch (error) {}
    },
}

post('bridgeReady')
