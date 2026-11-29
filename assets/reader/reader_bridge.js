import './foliate/view.js'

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

const handleTap = (x, target) => {
    if (target && target.closest && target.closest('a')) return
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
        handleTap(hostX / (view.clientWidth || 1), e.target)
    }, true)
}

view.addEventListener('load', e => {
    setupTapZones(e.detail.doc)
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
}

post('bridgeReady')
