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

let styleConfig = {
    fontSize: 18,
    fontFamily: 'literata',
    lineHeight: 1.7,
    background: '#F7ECE8',
    text: '#2E2023',
}

const buildCSS = cfg => `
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
        const width = doc.defaultView.innerWidth || 1
        handleTap(e.clientX / width, e.target)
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

view.addEventListener('relocate', e => {
    const d = e.detail
    post('relocate', {
        cfi: d.cfi ?? '',
        fraction: typeof d.fraction === 'number' ? d.fraction : 0,
        chapterIndex: d.section?.current ?? 0,
        chapterCount: d.section?.total ?? 0,
        chapterTitle: d.tocItem?.label ?? '',
        page: (d.location?.current ?? 0) + 1,
        totalPages: d.location?.total ?? 0,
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
            const file = new File([buffer], 'book.epub')
            await view.open(file)
            applyStyle()
            const cfi = options?.cfi
            await view.init({ lastLocation: cfi || null, showTextStart: !cfi })
            const metadata = view.book?.metadata ?? {}
            post('ready', {
                title: metadata.title ?? '',
                author: typeof metadata.creator === 'string' ? metadata.creator : '',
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
