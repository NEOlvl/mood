const wait = ms => new Promise(resolve => setTimeout(resolve, ms))

// Android predictive-back gestures begin in a narrow system-controlled strip
// at either physical screen edge. Treating those touches as reader swipes
// makes the page slide underneath the system back animation, so the paginator
// must not claim touches that start there. 28px covers the platform gesture
// zone while leaving normal in-content page-turn swipes intact.
const EDGE_GESTURE_INSET_PX = 28

const isScreenEdgeGesture = x => typeof x !== 'number'
    || x <= EDGE_GESTURE_INSET_PX
    || x >= globalThis.innerWidth - EDGE_GESTURE_INSET_PX

const debounce = (f, wait, immediate) => {
    let timeout
    return (...args) => {
        const later = () => {
            timeout = null
            if (!immediate) f(...args)
        }
        const callNow = immediate && !timeout
        if (timeout) clearTimeout(timeout)
        timeout = setTimeout(later, wait)
        if (callNow) f(...args)
    }
}

const lerp = (min, max, x) => x * (max - min) + min
const easeOutQuad = x => 1 - (1 - x) * (1 - x)
const animate = (a, b, duration, ease, render) => new Promise(resolve => {
    let start
    const step = now => {
        if (document.hidden) {
            render(lerp(a, b, 1))
            return resolve()
        }
        start ??= now
        const fraction = Math.min(1, (now - start) / duration)
        render(lerp(a, b, ease(fraction)))
        if (fraction < 1) requestAnimationFrame(step)
        else resolve()
    }
    if (document.hidden) {
        render(lerp(a, b, 1))
        return resolve()
    }
    requestAnimationFrame(step)
})

// collapsed range doesn't return client rects sometimes (or always?)
// try make get a non-collapsed range or element
const uncollapse = range => {
    if (!range?.collapsed) return range
    const { endOffset, endContainer } = range
    if (endContainer.nodeType === 1) {
        const node = endContainer.childNodes[endOffset]
        if (node?.nodeType === 1) return node
        return endContainer
    }
    if (endOffset + 1 < endContainer.length) range.setEnd(endContainer, endOffset + 1)
    else if (endOffset > 1) range.setStart(endContainer, endOffset - 1)
    else return endContainer.parentNode
    return range
}

const makeRange = (doc, node, start, end = start) => {
    const range = doc.createRange()
    range.setStart(node, start)
    range.setEnd(node, end)
    return range
}

// use binary search to find an offset value in a text node
const bisectNode = (doc, node, cb, start = 0, end = node.nodeValue.length) => {
    if (end - start === 1) {
        const result = cb(makeRange(doc, node, start), makeRange(doc, node, end))
        return result < 0 ? start : end
    }
    const mid = Math.floor(start + (end - start) / 2)
    const result = cb(makeRange(doc, node, start, mid), makeRange(doc, node, mid, end))
    return result < 0 ? bisectNode(doc, node, cb, start, mid)
        : result > 0 ? bisectNode(doc, node, cb, mid, end) : mid
}

const { SHOW_ELEMENT, SHOW_TEXT, SHOW_CDATA_SECTION,
    FILTER_ACCEPT, FILTER_REJECT, FILTER_SKIP } = NodeFilter

const filter = SHOW_ELEMENT | SHOW_TEXT | SHOW_CDATA_SECTION

// needed cause there seems to be a bug in `getBoundingClientRect()` in Firefox
// where it fails to include rects that have zero width and non-zero height
// (CSSOM spec says "rectangles [...] of which the height or width is not zero")
// which makes the visible range include an extra space at column boundaries
const getBoundingClientRect = target => {
    let top = Infinity, right = -Infinity, left = Infinity, bottom = -Infinity
    for (const rect of target.getClientRects()) {
        left = Math.min(left, rect.left)
        top = Math.min(top, rect.top)
        right = Math.max(right, rect.right)
        bottom = Math.max(bottom, rect.bottom)
    }
    return new DOMRect(left, top, right - left, bottom - top)
}

const getVisibleRange = (doc, start, end, mapRect) => {
    // first get all visible nodes
    const acceptNode = node => {
        const name = node.localName?.toLowerCase()
        // ignore all scripts, styles, and their children
        if (name === 'script' || name === 'style') return FILTER_REJECT
        if (node.nodeType === 1) {
            const { left, right } = mapRect(node.getBoundingClientRect())
            // no need to check child nodes if it's completely out of view
            if (right < start || left > end) return FILTER_REJECT
            // elements must be completely in view to be considered visible
            // because you can't specify offsets for elements
            if (left >= start && right <= end) return FILTER_ACCEPT
            // TODO: it should probably allow elements that do not contain text
            // because they can exceed the whole viewport in both directions
            // especially in scrolled mode
        } else {
            // ignore empty text nodes
            if (!node.nodeValue?.trim()) return FILTER_SKIP
            // create range to get rect
            const range = doc.createRange()
            range.selectNodeContents(node)
            const { left, right } = mapRect(range.getBoundingClientRect())
            // it's visible if any part of it is in view
            if (right >= start && left <= end) return FILTER_ACCEPT
        }
        return FILTER_SKIP
    }
    const walker = doc.createTreeWalker(doc.body, filter, { acceptNode })
    const nodes = []
    for (let node = walker.nextNode(); node; node = walker.nextNode())
        nodes.push(node)

    // we're only interested in the first and last visible nodes
    const from = nodes[0] ?? doc.body
    const to = nodes[nodes.length - 1] ?? from

    // find the offset at which visibility changes
    const startOffset = from.nodeType === 1 ? 0
        : bisectNode(doc, from, (a, b) => {
            const p = mapRect(getBoundingClientRect(a))
            const q = mapRect(getBoundingClientRect(b))
            if (p.right < start && q.left > start) return 0
            return q.left > start ? -1 : 1
        })
    const endOffset = to.nodeType === 1 ? 0
        : bisectNode(doc, to, (a, b) => {
            const p = mapRect(getBoundingClientRect(a))
            const q = mapRect(getBoundingClientRect(b))
            if (p.right < end && q.left > end) return 0
            return q.left > end ? -1 : 1
        })

    const range = doc.createRange()
    range.setStart(from, startOffset)
    range.setEnd(to, endOffset)
    return range
}

const selectionIsBackward = sel => {
    const range = document.createRange()
    range.setStart(sel.anchorNode, sel.anchorOffset)
    range.setEnd(sel.focusNode, sel.focusOffset)
    return range.collapsed
}

const setSelectionTo = (target, collapse) => {
    let range
    if (target.startContainer) range = target.cloneRange()
    else if (target.nodeType) {
        range = document.createRange()
        range.selectNode(target)
    }
    if (range) {
        const sel = range.startContainer.ownerDocument.defaultView.getSelection()
        if (sel) {
            sel.removeAllRanges()
            if (collapse === -1) range.collapse(true)
            else if (collapse === 1) range.collapse()
            sel.addRange(range)
        }
    }
}

const getDirection = doc => {
    const { defaultView } = doc
    const { writingMode, direction } = defaultView.getComputedStyle(doc.body)
    const vertical = writingMode === 'vertical-rl'
        || writingMode === 'vertical-lr'
    const rtl = doc.body.dir === 'rtl'
        || direction === 'rtl'
        || doc.documentElement.dir === 'rtl'
    return { vertical, rtl }
}

const getBackground = doc => {
    const bodyStyle = doc.defaultView.getComputedStyle(doc.body)
    return bodyStyle.backgroundColor === 'rgba(0, 0, 0, 0)'
        && bodyStyle.backgroundImage === 'none'
        ? doc.defaultView.getComputedStyle(doc.documentElement).background
        : bodyStyle.background
}

const makeMarginals = (length, part) => Array.from({ length }, () => {
    const div = document.createElement('div')
    const child = document.createElement('div')
    div.append(child)
    child.setAttribute('part', part)
    return div
})

const setStylesImportant = (el, styles) => {
    const { style } = el
    for (const [k, v] of Object.entries(styles)) style.setProperty(k, v, 'important')
}

class View {
    #observer = new ResizeObserver(() => this.expand())
    #element = document.createElement('div')
    #iframe = document.createElement('iframe')
    #contentRange = document.createRange()
    #overlayer
    #vertical = false
    #rtl = false
    #column = true
    #size
    #layout = {}
    #cancelLoad = null
    constructor({ container, onExpand }) {
        this.container = container
        this.onExpand = onExpand
        this.#iframe.setAttribute('part', 'filter')
        this.#element.append(this.#iframe)
        Object.assign(this.#element.style, {
            boxSizing: 'content-box',
            position: 'relative',
            overflow: 'hidden',
            flex: '0 0 auto',
            width: '100%', height: '100%',
            display: 'flex',
            justifyContent: 'center',
            alignItems: 'center',
        })
        Object.assign(this.#iframe.style, {
            overflow: 'hidden',
            border: '0',
            display: 'none',
            width: '100%', height: '100%',
        })
        // `allow-scripts` is needed for events because of WebKit bug
        // https://bugs.webkit.org/show_bug.cgi?id=218086
        this.#iframe.setAttribute('sandbox', 'allow-same-origin allow-scripts')
        this.#iframe.setAttribute('scrolling', 'no')
    }
    get element() {
        return this.#element
    }
    get document() {
        return this.#iframe.contentDocument
    }
    async load(src, afterLoad, beforeRender) {
        if (typeof src !== 'string') throw new Error(`${src} is not string`)
        return new Promise(resolve => {
            this.#cancelLoad = resolve
            this.#iframe.addEventListener('load', () => {
                this.#cancelLoad = null
                const doc = this.document
                afterLoad?.(doc)

                // it needs to be visible for Firefox to get computed style
                this.#iframe.style.display = 'block'
                const { vertical, rtl } = getDirection(doc)
                const background = getBackground(doc)
                this.#iframe.style.display = 'none'

                this.#vertical = vertical
                this.#rtl = rtl

                this.#contentRange.selectNodeContents(doc.body)
                const layout = beforeRender?.({ vertical, rtl, background })
                this.#iframe.style.display = 'block'
                this.render(layout)
                this.#observer.observe(doc.body)

                // the resize observer above doesn't work in Firefox
                // (see https://bugzilla.mozilla.org/show_bug.cgi?id=1832939)
                // until the bug is fixed we can at least account for font load
                doc.fonts.ready.then(() => this.expand())

                resolve()
            }, { once: true })
            this.#iframe.src = src
        })
    }
    render(layout) {
        if (!layout) return
        this.#column = layout.flow !== 'scrolled'
        this.#layout = layout
        if (this.#column) this.columnize(layout)
        else this.scrolled(layout)
    }
    scrolled({ gap, columnWidth }) {
        const vertical = this.#vertical
        const doc = this.document
        setStylesImportant(doc.documentElement, {
            'box-sizing': 'border-box',
            'padding': vertical ? `${gap}px 0` : `0 ${gap}px`,
            'column-width': 'auto',
            // `flow` is observable and the same section document can be
            // repaginated after it was columnized. Undo the multi-column
            // properties that `columnize()` installs; in particular a stale
            // `overflow: hidden` otherwise survives the switch to scrolling.
            'column-gap': 'normal',
            'column-fill': 'auto',
            'overflow': 'visible',
            'height': 'auto',
            'width': 'auto',
        })
        setStylesImportant(doc.body, {
            [vertical ? 'max-height' : 'max-width']: `${columnWidth}px`,
            'margin': 'auto',
        })
        this.setImageSize()
        this.expand()
    }
    columnize({ width, height, gap, columnWidth }) {
        const vertical = this.#vertical
        this.#size = vertical ? height : width

        const doc = this.document
        setStylesImportant(doc.documentElement, {
            'box-sizing': 'border-box',
            'column-width': `${Math.trunc(columnWidth)}px`,
            'column-gap': `${gap}px`,
            'column-fill': 'auto',
            ...(vertical
                ? { 'width': `${width}px` }
                : { 'height': `${height}px` }),
            'padding': vertical ? `${gap / 2}px 0` : `0 ${gap / 2}px`,
            'overflow': 'hidden',
            // force wrap long words
            'overflow-wrap': 'break-word',
            // reset some potentially problematic props
            'position': 'static', 'border': '0', 'margin': '0',
            'max-height': 'none', 'max-width': 'none',
            'min-height': 'none', 'min-width': 'none',
            // fix glyph clipping in WebKit
            '-webkit-line-box-contain': 'block glyphs replaced',
        })
        setStylesImportant(doc.body, {
            'max-height': 'none',
            'max-width': 'none',
            'margin': '0',
        })
        this.setImageSize()
        this.expand()
    }
    setImageSize() {
        const { width, height, margin } = this.#layout
        const vertical = this.#vertical
        const doc = this.document
        for (const el of doc.body.querySelectorAll('img, svg, video')) {
            // preserve max size if they are already set
            const { maxHeight, maxWidth } = doc.defaultView.getComputedStyle(el)
            setStylesImportant(el, {
                'max-height': vertical
                    ? (maxHeight !== 'none' && maxHeight !== '0px' ? maxHeight : '100%')
                    : `${height - margin * 2}px`,
                'max-width': vertical
                    ? `${width - margin * 2}px`
                    : (maxWidth !== 'none' && maxWidth !== '0px' ? maxWidth : '100%'),
                'object-fit': 'contain',
                'page-break-inside': 'avoid',
                'break-inside': 'avoid',
                'box-sizing': 'border-box',
            })
        }
    }
    expand() {
        const { documentElement } = this.document
        if (this.#column) {
            const side = this.#vertical ? 'height' : 'width'
            const otherSide = this.#vertical ? 'width' : 'height'
            const contentRect = this.#contentRange.getBoundingClientRect()
            const rootRect = documentElement.getBoundingClientRect()
            // offset caused by column break at the start of the page
            // which seem to be supported only by WebKit and only for horizontal writing
            const contentStart = this.#vertical ? 0
                : this.#rtl ? rootRect.right - contentRect.right : contentRect.left - rootRect.left
            const contentSize = contentStart + contentRect[side]
            const pageCount = Math.ceil(contentSize / this.#size)
            const expandedSize = pageCount * this.#size
            this.#element.style.padding = '0'
            this.#iframe.style[side] = `${expandedSize}px`
            this.#element.style[side] = `${expandedSize + this.#size * 2}px`
            this.#iframe.style[otherSide] = '100%'
            this.#element.style[otherSide] = '100%'
            documentElement.style[side] = `${this.#size}px`
            if (this.#overlayer) {
                this.#overlayer.element.style.margin = '0'
                this.#overlayer.element.style.left = this.#vertical ? '0' : `${this.#size}px`
                this.#overlayer.element.style.top = this.#vertical ? `${this.#size}px` : '0'
                this.#overlayer.element.style[side] = `${expandedSize}px`
                this.#overlayer.redraw()
            }
        } else {
            const side = this.#vertical ? 'width' : 'height'
            const otherSide = this.#vertical ? 'height' : 'width'
            const contentSize = documentElement.getBoundingClientRect()[side]
            const expandedSize = contentSize
            // The host grid already reserves fixed vertical chrome space in
            // scrolled mode. Do not also make that inset part of the scrollable
            // document: it would scroll away and expose the text underneath
            // the reader chrome after the first screenful.
            const padding = '0'
            this.#element.style.padding = padding
            this.#iframe.style[side] = `${expandedSize}px`
            this.#element.style[side] = `${expandedSize}px`
            this.#iframe.style[otherSide] = '100%'
            this.#element.style[otherSide] = '100%'
            if (this.#overlayer) {
                this.#overlayer.element.style.margin = padding
                this.#overlayer.element.style.left = '0'
                this.#overlayer.element.style.top = '0'
                this.#overlayer.element.style[side] = `${expandedSize}px`
                this.#overlayer.redraw()
            }
        }
        this.onExpand()
    }
    set overlayer(overlayer) {
        this.#overlayer = overlayer
        this.#element.append(overlayer.element)
    }
    get overlayer() {
        return this.#overlayer
    }
    destroy() {
        if (this.document) this.#observer.unobserve(this.document.body)
        // A view removed while its iframe is still loading never fires
        // `load`; settle the pending promise so callers cannot hang forever.
        this.#cancelLoad?.()
        this.#cancelLoad = null
    }
}

// NOTE: everything here assumes the so-called "negative scroll type" for RTL
export class Paginator extends HTMLElement {
    static observedAttributes = [
        'flow', 'gap', 'margin',
        'max-inline-size', 'max-block-size', 'max-column-count',
    ]
    #root = this.attachShadow({ mode: 'closed' })
    #observer = new ResizeObserver(() => this.render())
    #top
    #background
    #container
    #header
    #footer
    #view
    #views = new Map()
    #loadingViews = new Map()
    #viewSizes = new Map()
    #primaryIndex = -1
    #fillPromise = null
    #fillAgain = false
    #continuousScrollFrame = null
    #continuousGeneration = 0
    #vertical = false
    #rtl = false
    #margin = 0
    #index = -1
    #anchor = 0 // anchor view to a fraction (0-1), Range, or Element
    #anchorViewIndex = null
    #layoutSettleUntil = 0
    #layoutSettleTimer = null
    #locked = false // while true, prevent any further navigation
    #styles
    #styleMap = new WeakMap()
    #mediaQuery = matchMedia('(prefers-color-scheme: dark)')
    #mediaQueryListener
    #scrollBounds
    #touchState
    #touchScrolled
    #lastVisibleRange
    #selectionActive = false
    #selectionLock
    #lastPointerType = ''
    #selectionLockRequired = true
    constructor() {
        super()
        this.#root.innerHTML = `<style>
        :host {
            display: block;
            container-type: size;
        }
        :host, #top {
            box-sizing: border-box;
            position: relative;
            overflow: hidden;
            width: 100%;
            height: 100%;
        }
        #top {
            --_gap: 4.5%;
            --_margin: 48px;
            --_max-inline-size: 720px;
            --_max-block-size: 1440px;
            --_max-column-count: 2;
            --_max-column-count-portrait: 1;
            --_max-column-count-spread: var(--_max-column-count);
            --_half-gap: calc(var(--_gap) / 2);
            --_max-width: calc(var(--_max-inline-size) * var(--_max-column-count-spread));
            --_max-height: var(--_max-block-size);
            display: grid;
            grid-template-columns:
                minmax(var(--_half-gap), 1fr)
                var(--_half-gap)
                minmax(0, calc(var(--_max-width) - var(--_gap)))
                var(--_half-gap)
                minmax(var(--_half-gap), 1fr);
            grid-template-rows:
                minmax(var(--_margin), 1fr)
                minmax(0, var(--_max-height))
                minmax(var(--_margin), 1fr);
            &.vertical {
                --_max-column-count-spread: var(--_max-column-count-portrait);
                --_max-width: var(--_max-block-size);
                --_max-height: calc(var(--_max-inline-size) * var(--_max-column-count-spread));
            }
            @container (orientation: portrait) {
                & {
                    --_max-column-count-spread: var(--_max-column-count-portrait);
                }
                &.vertical {
                    --_max-column-count-spread: var(--_max-column-count);
                }
            }
        }
        #background {
            grid-column: 1 / -1;
            grid-row: 1 / -1;
        }
        #container {
            grid-column: 2 / 5;
            grid-row: 2;
            overflow: hidden;
            display: flex;
            flex-direction: row;
            overflow-anchor: none;
        }
        :host([dir="rtl"]) #container {
            flex-direction: row-reverse;
        }
        #container.vertical {
            flex-direction: column;
        }
        :host([flow="scrolled"]) #container {
            grid-column: 1 / -1;
            /* Keep the same fixed vertical reading inset as paginated mode.
               foliate's stock scrolled layout uses the full height and instead
               makes the margin part of the scrollable content; after a few
               lines of scrolling that lets text run underneath the reader's
               translucent top and progress chrome. */
            grid-row: 2;
            overflow: auto;
            flex-direction: column;
        }
        :host([flow="scrolled"]) #container.vertical {
            flex-direction: row-reverse;
        }
        #header {
            grid-column: 3 / 4;
            grid-row: 1;
        }
        #footer {
            grid-column: 3 / 4;
            grid-row: 3;
            align-self: end;
        }
        #header, #footer {
            display: grid;
            height: var(--_margin);
        }
        :is(#header, #footer) > * {
            display: flex;
            align-items: center;
            min-width: 0;
        }
        :is(#header, #footer) > * > * {
            width: 100%;
            overflow: hidden;
            white-space: nowrap;
            text-overflow: ellipsis;
            text-align: center;
            font-size: .75em;
            opacity: .6;
        }
        </style>
        <div id="top">
            <div id="background" part="filter"></div>
            <div id="header"></div>
            <div id="container"></div>
            <div id="footer"></div>
        </div>
        `

        this.#top = this.#root.getElementById('top')
        this.#background = this.#root.getElementById('background')
        this.#container = this.#root.getElementById('container')
        this.#header = this.#root.getElementById('header')
        this.#footer = this.#root.getElementById('footer')

        this.#observer.observe(this.#container)
        this.#container.addEventListener('scroll', () => {
            // Chromium's touch-selection edge autoscroll writes directly to
            // the container. Reversing only on touchend is too late: the
            // columns can remain visibly half-translated while the selection
            // is still open. Keep the aligned offset pinned for every scroll
            // notification caused by that native gesture.
            if (!this.scrolled && this.#selectionActive && this.#selectionLockRequired)
                this.#enforceSelectionLock()
            if (this.scrolled) this.#scheduleContinuousScrollSync()
            this.dispatchEvent(new Event('scroll'))
        })
        this.#container.addEventListener('scroll', debounce(() => {
            if (this.scrolled) this.#afterScroll('scroll')
        }, 150))

        const opts = { passive: false }
        this.addEventListener('touchstart', this.#onTouchStart.bind(this), opts)
        this.addEventListener('touchmove', this.#onTouchMove.bind(this), opts)
        this.addEventListener('touchend', this.#onTouchEnd.bind(this))
        this.addEventListener('load', ({ detail: { doc } }) => {
            doc.addEventListener('touchstart', this.#onTouchStart.bind(this), opts)
            doc.addEventListener('touchmove', this.#onTouchMove.bind(this), opts)
            doc.addEventListener('touchend', this.#onTouchEnd.bind(this))
        })

        this.addEventListener('relocate', ({ detail }) => {
            if (detail.reason === 'selection') setSelectionTo(this.#anchor, 0)
            else if (detail.reason === 'navigation') {
                if (this.#anchor === 1) setSelectionTo(detail.range, 1)
                else if (typeof this.#anchor === 'number')
                    setSelectionTo(detail.range, -1)
                else setSelectionTo(this.#anchor, -1)
            }
        })
        const checkPointerSelection = debounce((range, sel) => {
            if (!sel.rangeCount) return
            const selRange = sel.getRangeAt(0)
            const backward = selectionIsBackward(sel)
            if (backward && selRange.compareBoundaryPoints(Range.START_TO_START, range) < 0)
                this.prev()
            else if (!backward && selRange.compareBoundaryPoints(Range.END_TO_END, range) > 0)
                this.next()
        }, 700)
        this.addEventListener('load', ({ detail: { doc } }) => {
            let isPointerSelecting = false
            // Automatic page advancement while dragging a selection is useful
            // with a desktop mouse, but disastrous for touch selection: Android
            // selection handles continuously adjust the range, and treating
            // those adjustments as an edge drag makes foliate turn pages by
            // itself. The range then spans whole columns/pages and WebView
            // paints the enormous pink blocks seen on phones.
            doc.addEventListener('pointerdown', e => {
                this.#lastPointerType = e.pointerType ?? ''
                isPointerSelecting = e.pointerType === 'mouse'
            })
            doc.addEventListener('pointerup', () => isPointerSelecting = false)
            let isKeyboardSelecting = false
            doc.addEventListener('keydown', () => isKeyboardSelecting = true)
            doc.addEventListener('keyup', () => isKeyboardSelecting = false)
            doc.addEventListener('selectionchange', () => {
                const sel = doc.getSelection()
                const selectionActive = !!sel && !sel.isCollapsed
                    && sel.toString().trim().length > 0
                if (selectionActive) {
                    if (!this.#selectionActive
                        || this.#selectionLock?.index !== this.#index) {
                        this.#selectionLock = {
                            index: this.#index,
                            offset: this.#container[this.scrollProp],
                        }
                        // Mouse selection has a deliberate paginate-by-drag
                        // path below. Touch selection does not; on Android the
                        // same edge gesture is Chromium's autoscroll and must
                        // be pinned instead.
                        this.#selectionLockRequired = this.#lastPointerType !== 'mouse'
                    }
                    this.#selectionActive = true
                } else {
                    const wasActive = this.#selectionActive
                    this.#selectionActive = false
                    if (wasActive) this.#restoreSelectionLock()
                }
                if (this.scrolled) return
                const range = this.#lastVisibleRange
                if (!range) return
                if (!sel.rangeCount) return
                if (isPointerSelecting && sel.type === 'Range')
                    checkPointerSelection(range, sel)
                else if (isKeyboardSelecting) {
                    const selRange = sel.getRangeAt(0).cloneRange()
                    const backward = selectionIsBackward(sel)
                    if (!backward) selRange.collapse()
                    this.#scrollToAnchor(selRange)
                }
            })
            doc.addEventListener('focusin', e => this.scrolled ? null :
                // NOTE: `requestAnimationFrame` is needed in WebKit
                requestAnimationFrame(() => this.#scrollToAnchor(e.target)))
        })

        this.#mediaQueryListener = () => {
            if (!this.#view) return
            this.#background.style.background = getBackground(this.#view.document)
        }
        this.#mediaQuery.addEventListener('change', this.#mediaQueryListener)
    }
    attributeChangedCallback(name, _, value) {
        switch (name) {
            case 'flow':
                this.render()
                break
            case 'gap':
            case 'margin':
            case 'max-block-size':
            case 'max-column-count':
                this.#top.style.setProperty('--_' + name, value)
                break
            case 'max-inline-size':
                // needs explicit `render()` as it doesn't necessarily resize
                this.#top.style.setProperty('--_' + name, value)
                this.render()
                break
        }
    }
    open(book) {
        this.bookDir = book.dir
        this.sections = book.sections
        book.transformTarget?.addEventListener('data', ({ detail }) => {
            if (detail.type !== 'text/css') return
            const w = innerWidth
            const h = innerHeight
            detail.data = Promise.resolve(detail.data).then(data => data
                // unprefix as most of the props are (only) supported unprefixed
                .replace(/(?<=[{\s;])-epub-/gi, '')
                // replace vw and vh as they cause problems with layout
                .replace(/(\d*\.?\d+)vw/gi, (_, d) => parseFloat(d) * w / 100 + 'px')
                .replace(/(\d*\.?\d+)vh/gi, (_, d) => parseFloat(d) * h / 100 + 'px')
                // `page-break-*` unsupported in columns; replace with `column-break-*`
                .replace(/page-break-(after|before|inside)\s*:/gi, (_, x) =>
                    `-webkit-column-break-${x}:`)
                .replace(/break-(after|before|inside)\s*:\s*(avoid-)?page/gi, (_, x, y) =>
                    `break-${x}: ${y ?? ''}column`))
        })
    }

    #continuousPosition() {
        return Math.abs(this.#container[this.scrollProp] || 0)
    }
    #setContinuousPosition(offset) {
        const clamped = Math.max(0, offset)
        this.#container[this.scrollProp] = this.scrolled && this.#vertical ? -clamped : clamped
    }
    #getViewOffset(index) {
        let offset = 0
        for (const [i, view] of [...this.#views.entries()].sort(([a], [b]) => a - b)) {
            if (i === index) return offset
            offset += view.element.getBoundingClientRect()[this.sideProp]
        }
        return offset
    }
    #continuousStripSize() {
        let total = 0
        for (const [, view] of this.#views)
            total += view.element.getBoundingClientRect()[this.sideProp]
        return total
    }
    #continuousEndDistance() {
        return this.#continuousStripSize() - (this.#continuousPosition() + this.size)
    }
    #scheduleContinuousScrollSync() {
        if (!this.scrolled || this.#continuousScrollFrame != null) return
        this.#continuousScrollFrame = requestAnimationFrame(() => {
            this.#continuousScrollFrame = null
            if (!this.scrolled) return
            this.#detectPrimaryView()
            this.#scheduleContinuousFill()
        })
    }
    #detectPrimaryView() {
        if (!this.#views.size) return
        const position = this.#continuousPosition()
        const probe = position + Math.min(8, Math.max(1, this.size * .02))
        let offset = 0
        let chosen = null
        for (const [index, view] of [...this.#views.entries()].sort(([a], [b]) => a - b)) {
            const size = view.element.getBoundingClientRect()[this.sideProp]
            if (size > 0 && chosen == null) chosen = index
            if (size > 0 && probe < offset + size) {
                chosen = index
                break
            }
            if (size > 0) chosen = index
            offset += size
        }
        if (chosen == null || chosen === this.#primaryIndex) return
        this.#primaryIndex = chosen
        this.#index = chosen
        this.#view = this.#views.get(chosen) ?? this.#view
    }
    #createContinuousView(index) {
        const existing = this.#views.get(index)
        if (existing) return existing
        const view = new View({
            container: this,
            onExpand: () => this.#onContinuousExpand(index),
        })
        view.moodRendered = false
        const side = this.sideProp
        const otherSide = side === 'height' ? 'width' : 'height'
        view.element.style[side] = '0px'
        view.element.style[otherSide] = '100%'
        this.#views.set(index, view)
        this.#viewSizes.set(index, 0)
        const sorted = [...this.#views.keys()].sort((a, b) => a - b)
        const next = sorted.find(i => i > index)
        if (next != null) this.#container.insertBefore(view.element, this.#views.get(next).element)
        else this.#container.append(view.element)
        return view
    }
    #releaseContinuousView(index) {
        const view = this.#views.get(index)
        if (!view) return
        const size = view.element.getBoundingClientRect()[this.sideProp]
            || this.#viewSizes.get(index) || 0
        const offset = this.#getViewOffset(index)
        const position = this.#continuousPosition()
        const beforeViewport = index < this.#primaryIndex && offset + size <= position + 1
        view.moodCancelled = true
        view.destroy()
        view.element.remove()
        this.#views.delete(index)
        this.#viewSizes.delete(index)
        if (beforeViewport) this.#setContinuousPosition(position - size)
        if (!view.moodSectionUnloaded) {
            view.moodSectionUnloaded = true
            this.sections[index]?.unload?.()
        }
    }
    #clearContinuousViewsExcept(keep) {
        for (const index of [...this.#views.keys()])
            if (!keep.has(index)) this.#releaseContinuousView(index)
    }
    #collapseContinuousViews() {
        if (!this.#views.size) return
        const primary = this.#views.get(this.#primaryIndex) ?? null
        for (const [index, view] of [...this.#views.entries()])
            if (view !== primary) this.#releaseContinuousView(index)
        if (primary) {
            this.#view = primary
            if (this.#primaryIndex >= 0) this.#index = this.#primaryIndex
            primary.onExpand = () => this.#scrollToAnchor(this.#anchor)
            if (!primary.element.isConnected) this.#container.append(primary.element)
        }
        this.#views.clear()
        this.#viewSizes.clear()
        this.#continuousGeneration++
    }
    #adoptCurrentViewIntoContinuous() {
        if (!this.scrolled || !this.#view || this.#index < 0 || this.#views.size) return
        this.#view.moodRendered = true
        this.#views.set(this.#index, this.#view)
        this.#viewSizes.set(this.#index,
            this.#view.element.getBoundingClientRect()[this.sideProp])
        const index = this.#index
        this.#view.onExpand = () => this.#onContinuousExpand(index)
        this.#primaryIndex = index
    }
    #loadContinuousSection(index) {
        if (!this.#canGoToIndex(index) || this.sections[index]?.linear === 'no')
            return Promise.resolve(null)
        const pending = this.#loadingViews.get(index)
        if (pending) return pending
        const existing = this.#views.get(index)
        if (existing?.moodRendered) return Promise.resolve(existing)
        const generation = this.#continuousGeneration
        let promise
        promise = (async () => {
            const section = this.sections[index]
            let src
            try {
                src = await section.load()
            } catch (error) {
                console.warn(error)
                console.warn(new Error(`Failed to load section ${index}`))
                return null
            }
            if (!src) return null
            if (generation !== this.#continuousGeneration || !this.scrolled) {
                section.unload?.()
                return null
            }
            const view = this.#createContinuousView(index)
            try {
                const afterLoad = doc => {
                    if (doc.head) {
                        const $styleBefore = doc.createElement('style')
                        doc.head.prepend($styleBefore)
                        const $style = doc.createElement('style')
                        doc.head.append($style)
                        this.#styleMap.set(doc, [$styleBefore, $style])
                    }
                    this.setStyles(this.#styles)
                    this.dispatchEvent(new CustomEvent('load', { detail: { doc, index } }))
                }
                await view.load(src, afterLoad, this.#beforeRender.bind(this))
                if (view.moodCancelled || this.#views.get(index) !== view) return null
                if (generation !== this.#continuousGeneration || !this.scrolled) {
                    this.#releaseContinuousView(index)
                    return null
                }
                view.moodRendered = true
                this.dispatchEvent(new CustomEvent('create-overlayer', {
                    detail: {
                        doc: view.document, index,
                        attach: overlayer => view.overlayer = overlayer,
                    },
                }))
                return view
            } catch (error) {
                console.warn(error)
                console.warn(new Error(`Failed to render section ${index}`))
                this.#releaseContinuousView(index)
                return null
            }
        })().finally(() => {
            if (this.#loadingViews.get(index) === promise) this.#loadingViews.delete(index)
        })
        this.#loadingViews.set(index, promise)
        return promise
    }
    #continuousViewEnd(index) {
        const view = this.#views.get(index)
        if (!view) return 0
        return this.#getViewOffset(index) + view.element.getBoundingClientRect()[this.sideProp]
    }
    // The set is always a contiguous run of sections around the primary one:
    // the immediate neighbours, extended only while the loaded strip leaves
    // less than two screens of content before/after the viewport. A section
    // that is part of the run can never be dropped just because a farther one
    // became wanted, which used to make short chapters load and unload each
    // other forever and starve the strip of scrollable height.
    #desiredContinuousIndices() {
        const desired = new Set()
        const primary = this.#primaryIndex
        if (!this.#canGoToIndex(primary)) return desired
        desired.add(primary)
        const lookahead = this.size * 2
        const rendered = index => !!this.#views.get(index)?.moodRendered
        const position = this.#continuousPosition()
        let hi = primary
        for (let step = 0; step < 8; step++) {
            const next = this.#adjacentIndex(1, hi)
            if (next == null) break
            if (step > 0 && !(rendered(hi)
                && this.#continuousViewEnd(hi) - (position + this.size) < lookahead)) break
            desired.add(next)
            hi = next
        }
        let lo = primary
        for (let step = 0; step < 6; step++) {
            const prev = this.#adjacentIndex(-1, lo)
            if (prev == null) break
            if (step > 0 && !(rendered(lo)
                && position - this.#getViewOffset(lo) < lookahead)) break
            desired.add(prev)
            lo = prev
        }
        return desired
    }
    async #fillContinuousWindowOnce() {
        if (!this.scrolled || !this.#canGoToIndex(this.#primaryIndex)) return
        const desired = this.#desiredContinuousIndices()
        const ordered = [...desired].sort((a, b) => a === this.#primaryIndex ? -1
            : b === this.#primaryIndex ? 1 : a - b)
        await Promise.all(ordered.map(index => this.#loadContinuousSection(index)))
        this.#trimContinuousViews()
    }
    #scheduleContinuousFill() {
        if (!this.scrolled || this.#primaryIndex < 0) return Promise.resolve()
        if (this.#fillPromise) {
            this.#fillAgain = true
            return this.#fillPromise
        }
        this.#fillPromise = (async () => {
            // Each pass may reveal that the strip is still shorter than the
            // lookahead, which only becomes known once the sections requested
            // by the previous pass have been measured.
            for (let pass = 0; pass < 12 && this.scrolled; pass++) {
                this.#fillAgain = false
                await this.#fillContinuousWindowOnce()
                const pending = [...this.#desiredContinuousIndices()]
                    .some(index => !this.#views.get(index)?.moodRendered)
                if (!this.#fillAgain && !pending) break
            }
        })().finally(() => {
            this.#fillPromise = null
        })
        return this.#fillPromise
    }
    #trimContinuousViews() {
        if (!this.scrolled || !this.#views.size) return
        const desired = this.#desiredContinuousIndices()
        desired.add(this.#primaryIndex)
        for (const index of [...this.#views.keys()])
            if (!desired.has(index) && !this.#loadingViews.has(index))
                this.#releaseContinuousView(index)
    }
    // After a relayout the exact same text must stay under the same viewport
    // line even though the sections around it keep changing height. Re-apply
    // the anchor whenever a section re-measures, debounced, until the layout
    // has been quiet or the deadline passes. A deliberate user scroll cancels
    // the settle so reading is never yanked back.
    #armLayoutSettle() {
        if (!this.scrolled) return
        this.#layoutSettleUntil = performance.now() + 2500
        this.#scheduleLayoutSettle()
    }
    #scheduleLayoutSettle() {
        if (!this.scrolled || this.#layoutSettleTimer != null) return
        if (performance.now() > this.#layoutSettleUntil) return
        this.#layoutSettleTimer = setTimeout(() => {
            this.#layoutSettleTimer = null
            if (!this.scrolled || performance.now() > this.#layoutSettleUntil) return
            this.#scrollToAnchor(this.#anchor, 'anchor')
        }, 120)
    }
    #onContinuousExpand(index) {
        const view = this.#views.get(index)
        if (!view) return
        const size = view.element.getBoundingClientRect()[this.sideProp]
        const previous = this.#viewSizes.get(index)
        this.#viewSizes.set(index, size)
        if (previous != null && Math.abs(size - previous) > .5 && index < this.#primaryIndex) {
            const position = this.#continuousPosition()
            const offset = this.#getViewOffset(index)
            if (offset + previous <= position + 1)
                this.#setContinuousPosition(position + size - previous)
        }
        this.#scheduleContinuousFill()
        this.#scheduleLayoutSettle()
    }
    #prepareContinuousTarget(index) {
        const keep = new Set([index])
        for (const dir of [-1, 1]) {
            let cursor = index
            for (let step = 0; step < 2; step++) {
                const adjacent = this.#adjacentIndex(dir, cursor)
                if (adjacent == null || !this.#views.has(adjacent)) break
                keep.add(adjacent)
                cursor = adjacent
            }
        }
        this.#clearContinuousViewsExcept(keep)
    }
    async #displayContinuous({ index, anchor, select } = {}) {
        if (!this.#canGoToIndex(index)) return
        this.#prepareContinuousTarget(index)
        this.#primaryIndex = index
        this.#index = index
        const hasFocus = this.#view?.document?.hasFocus()
        const nextIndex = this.#adjacentIndex(1, index)
        const targetPromise = this.#loadContinuousSection(index)
        const nextPromise = nextIndex != null ? this.#loadContinuousSection(nextIndex) : null
        const view = await targetPromise
        if (!view) return
        this.#view = view
        this.#primaryIndex = index
        this.#index = index
        try {
            const resolvedAnchor = (typeof anchor === 'function'
                ? anchor(view.document) : anchor) ?? 0
            await this.scrollToAnchor(resolvedAnchor, select)
        } catch (e) {
            console.warn('Could not resolve navigation anchor; using section start', e)
            await this.scrollToAnchor(0, select)
        }
        if (nextPromise && this.#continuousEndDistance() < this.size * 2) await nextPromise
        if (hasFocus) this.focusView()
        this.#scheduleContinuousFill()
    }
    #getContinuousVisibleRange() {
        if (!this.#views.size) return null
        const viewportStart = this.#continuousPosition()
        const viewportEnd = viewportStart + this.size
        const probe = viewportStart + Math.min(8, Math.max(1, this.size * .02))
        const candidates = []
        let offset = 0
        for (const [index, view] of [...this.#views.entries()].sort(([a], [b]) => a - b)) {
            const size = view.element.getBoundingClientRect()[this.sideProp]
            if (size > 0 && offset + size > viewportStart && offset < viewportEnd) {
                candidates.push({
                    index, view, offset, size,
                    coversProbe: probe >= offset && probe < offset + size,
                })
            }
            offset += size
        }
        candidates.sort((a, b) => (b.coversProbe ? 1 : 0) - (a.coversProbe ? 1 : 0)
            || a.offset - b.offset)
        let collapsed = null
        for (const candidate of candidates) {
            const doc = candidate.view.document
            if (!doc?.body) continue
            const localStart = Math.max(0, Math.min(candidate.size, viewportStart - candidate.offset))
            const localEnd = Math.max(0, Math.min(candidate.size, viewportEnd - candidate.offset))
            if (localEnd <= localStart) continue
            const range = getVisibleRange(doc, localStart, localEnd,
                this.#getRectMapper(candidate.view))
            if (!range) continue
            if (!range.collapsed) return { range, index: candidate.index }
            collapsed ??= { range, index: candidate.index }
        }
        return collapsed
    }
    #fractionInContinuousSection(index) {
        const view = this.#views.get(index)
        if (!view) return 0
        const viewSize = view.element.getBoundingClientRect()[this.sideProp]
        const scrollable = Math.max(1, viewSize - this.size)
        const local = Math.max(0, Math.min(scrollable,
            this.#continuousPosition() - this.#getViewOffset(index)))
        return Math.max(0, Math.min(1, local / scrollable))
    }
    async #continuousScrollStep(dir, distance) {
        const amount = distance ?? this.size
        const position = this.#continuousPosition()
        if (dir > 0) {
            const max = this.maxReachableStart
            if (position < max - 1)
                return this.#scrollTo(Math.min(max, position + amount), null, true)
            const sorted = [...this.#views.keys()].sort((a, b) => a - b)
            const nextIndex = this.#adjacentIndex(1, sorted[sorted.length - 1] ?? this.#primaryIndex)
            if (nextIndex == null) return
            await this.#loadContinuousSection(nextIndex)
            const newPosition = this.#continuousPosition()
            const newMax = this.maxReachableStart
            if (newPosition < newMax - 1)
                return this.#scrollTo(Math.min(newMax, newPosition + amount), null, true)
            return
        }
        if (position > 1)
            return this.#scrollTo(Math.max(0, position - amount), null, true)
        const sorted = [...this.#views.keys()].sort((a, b) => a - b)
        const prevIndex = this.#adjacentIndex(-1, sorted[0] ?? this.#primaryIndex)
        if (prevIndex == null) return
        await this.#loadContinuousSection(prevIndex)
        const newPosition = this.#continuousPosition()
        return this.#scrollTo(Math.max(0, newPosition - amount), null, true)
    }
    #createView() {
        if (this.#views.size) this.#collapseContinuousViews()
        if (this.#view) {
            this.#view.destroy()
            this.#container.removeChild(this.#view.element)
        }
        this.#view = new View({
            container: this,
            onExpand: () => this.#scrollToAnchor(this.#anchor),
        })
        this.#container.append(this.#view.element)
        return this.#view
    }
    #beforeRender({ vertical, rtl, background }) {
        this.#vertical = vertical
        this.#rtl = rtl
        this.#top.classList.toggle('vertical', vertical)
        this.#container.classList.toggle('vertical', vertical)

        // set background to `doc` background
        // this is needed because the iframe does not fill the whole element
        this.#background.style.background = background

        const { width, height } = this.#container.getBoundingClientRect()
        const size = vertical ? height : width

        const style = getComputedStyle(this.#top)
        const maxInlineSize = parseFloat(style.getPropertyValue('--_max-inline-size'))
        const maxColumnCount = parseInt(style.getPropertyValue('--_max-column-count-spread'))
        const margin = parseFloat(style.getPropertyValue('--_margin'))
        this.#margin = margin

        const g = parseFloat(style.getPropertyValue('--_gap')) / 100
        // The gap will be a percentage of the #container, not the whole view.
        // This means the outer padding will be bigger than the column gap. Let
        // `a` be the gap percentage. The actual percentage for the column gap
        // will be (1 - a) * a. Let us call this `b`.
        //
        // To make them the same, we start by shrinking the outer padding
        // setting to `b`, but keep the column gap setting the same at `a`. Then
        // the actual size for the column gap will be (1 - b) * a. Repeating the
        // process again and again, we get the sequence
        //     x₁ = (1 - b) * a
        //     x₂ = (1 - x₁) * a
        //     ...
        // which converges to x = (1 - x) * a. Solving for x, x = a / (1 + a).
        // So to make the spacing even, we must shrink the outer padding with
        //     f(x) = x / (1 + x).
        // But we want to keep the outer padding, and make the inner gap bigger.
        // So we apply the inverse, f⁻¹ = -x / (x - 1) to the column gap.
        const gap = -g / (g - 1) * size

        const flow = this.getAttribute('flow')
        if (flow === 'scrolled') {
            // FIXME: vertical-rl only, not -lr
            this.setAttribute('dir', vertical ? 'rtl' : 'ltr')
            this.#top.style.padding = '0'
            const columnWidth = maxInlineSize

            this.heads = null
            this.feet = null
            this.#header.replaceChildren()
            this.#footer.replaceChildren()

            return { flow, margin, gap, columnWidth }
        }

        const divisor = Math.min(maxColumnCount, Math.ceil(size / maxInlineSize))
        const columnWidth = (size / divisor) - gap
        this.setAttribute('dir', rtl ? 'rtl' : 'ltr')

        const marginalDivisor = vertical
            ? Math.min(2, Math.ceil(width / maxInlineSize))
            : divisor
        const marginalStyle = {
            gridTemplateColumns: `repeat(${marginalDivisor}, 1fr)`,
            gap: `${gap}px`,
            direction: this.bookDir === 'rtl' ? 'rtl' : 'ltr',
        }
        Object.assign(this.#header.style, marginalStyle)
        Object.assign(this.#footer.style, marginalStyle)
        const heads = makeMarginals(marginalDivisor, 'head')
        const feet = makeMarginals(marginalDivisor, 'foot')
        this.heads = heads.map(el => el.children[0])
        this.feet = feet.map(el => el.children[0])
        this.#header.replaceChildren(...heads)
        this.#footer.replaceChildren(...feet)

        return { height, width, margin, gap, columnWidth }
    }
    render() {
        if (this.scrolled) {
            this.#adoptCurrentViewIntoContinuous()
            if (!this.#view) return
            const layout = this.#beforeRender({
                vertical: this.#vertical,
                rtl: this.#rtl,
            })
            for (const [, view] of this.#views)
                if (view.document) view.render(layout)
            this.#scrollToAnchor(this.#anchor)
            // The sections re-measure asynchronously after a relayout
            // (webfonts, images, resize observers). The first anchor scroll
            // above therefore lands on intermediate geometry; keep re-anchoring
            // as the strip settles or the text visibly drifts up/down.
            this.#armLayoutSettle()
            this.#scheduleContinuousFill()
            return
        }
        if (this.#views.size) this.#collapseContinuousViews()
        if (!this.#view) return
        this.#view.render(this.#beforeRender({
            vertical: this.#vertical,
            rtl: this.#rtl,
        }))
        this.#scrollToAnchor(this.#anchor)
    }
    get scrolled() {
        return this.getAttribute('flow') === 'scrolled'
    }
    get scrollProp() {
        const { scrolled } = this
        return this.#vertical ? (scrolled ? 'scrollLeft' : 'scrollTop')
            : scrolled ? 'scrollTop' : 'scrollLeft'
    }
    get sideProp() {
        const { scrolled } = this
        return this.#vertical ? (scrolled ? 'width' : 'height')
            : scrolled ? 'height' : 'width'
    }
    get size() {
        return this.#container.getBoundingClientRect()[this.sideProp]
    }
    get viewSize() {
        return this.#view?.element?.getBoundingClientRect?.()[this.sideProp] ?? 0
    }
    get scrollableSize() {
        return Math.max(1, this.viewSize - this.size)
    }
    get start() {
        if (this.scrolled && this.#views.size) {
            const viewSize = this.viewSize
            const local = this.#continuousPosition() - this.#getViewOffset(this.#primaryIndex)
            return Math.max(0, Math.min(viewSize, local))
        }
        return Math.abs(this.#container[this.scrollProp])
    }
    get end() {
        return this.start + this.size
    }
    // The furthest scroll offset the container can physically reach.
    // scrollHeight/clientHeight are the engine's own clamped integers, while
    // viewSize is fractional rect math that can end up a few pixels beyond
    // the last reachable position. Boundary checks must use this value:
    // comparing against viewSize deadlocks chapters whose content height
    // rounds unfavourably, because the scroll can never arrive "close
    // enough" to the theoretical end to satisfy a strict tolerance.
    get maxReachableStart() {
        const element = this.#container
        const max = this.scrollProp === 'scrollLeft'
            ? element.scrollWidth - element.clientWidth
            : element.scrollHeight - element.clientHeight
        return Math.max(0, max)
    }
    reachedScrolledEnd(epsilon = 8) {
        const position = this.scrolled && this.#views.size
            ? this.#continuousPosition() : this.start
        return position >= this.maxReachableStart - epsilon
    }
    reachedScrolledStart(epsilon = 4) {
        const position = this.scrolled && this.#views.size
            ? this.#continuousPosition() : this.start
        return position <= epsilon
    }
    get page() {
        return Math.floor(((this.start + this.end) / 2) / this.size)
    }
    get pages() {
        return Math.round(this.viewSize / this.size)
    }
    scrollBy(dx, dy) {
        const delta = this.#vertical ? dy : dx
        const element = this.#container
        const { scrollProp } = this
        const [offset, a, b] = this.#scrollBounds
        const rtl = this.#rtl
        const min = rtl ? offset - b : offset - a
        const max = rtl ? offset + a : offset + b
        element[scrollProp] = Math.max(min, Math.min(max,
            element[scrollProp] + delta))
    }
    snap(vx, vy) {
        const velocity = this.#vertical ? vy : vx
        const [offset, a, b] = this.#scrollBounds
        const { start, end, pages, size } = this
        const min = Math.abs(offset) - a
        const max = Math.abs(offset) + b
        const d = velocity * (this.#rtl ? -size : size)
        const page = Math.floor(
            Math.max(min, Math.min(max, (start + end) / 2
                + (isNaN(d) ? 0 : d))) / size)

        this.#scrollToPage(page, 'snap').then(() => {
            const dir = page <= 0 ? -1 : page >= pages - 1 ? 1 : null
            if (dir) return this.#goTo({
                index: this.#adjacentIndex(dir),
                anchor: dir < 0 ? () => 1 : () => 0,
            })
        })
    }
    #onTouchStart(e) {
        this.#layoutSettleUntil = 0
        const touch = e.changedTouches[0]
        if (isScreenEdgeGesture(touch?.screenX)) {
            this.#touchState = null
            this.#touchScrolled = false
            return
        }
        this.#touchState = {
            x: touch?.screenX, y: touch?.screenY,
            startY: touch?.screenY,
            t: e.timeStamp,
            vx: 0, xy: 0,
        }
    }
    #onTouchMove(e) {
        const state = this.#touchState
        if (!state) return
        if (state.pinched) return
        state.pinched = globalThis.visualViewport.scale > 1
        if (this.scrolled) {
            if (!state.pinched) {
                const touch = e.changedTouches[0]
                state.x = touch.screenX
                state.y = touch.screenY
                state.t = e.timeStamp
            }
            return
        }
        if (state.pinched) return
        if (e.touches.length > 1) {
            if (this.#touchScrolled) e.preventDefault()
            return
        }
        e.preventDefault()
        // Chromium expands touch selections while the same finger moves near
        // the viewport edge. That gesture must never be interpreted as a
        // horizontal page pan; otherwise the touchend snap either leaves the
        // columns between pages or turns a page the user never asked for.
        if (this.#selectionActive) {
            this.#enforceSelectionLock()
            return
        }
        const touch = e.changedTouches[0]
        const x = touch.screenX, y = touch.screenY
        const dx = state.x - x, dy = state.y - y
        const dt = e.timeStamp - state.t
        state.x = x
        state.y = y
        state.t = e.timeStamp
        state.vx = dx / dt
        state.vy = dy / dt
        this.#touchScrolled = true
        this.scrollBy(dx, dy)
    }
    #enforceSelectionLock() {
        const lock = this.#selectionLock
        if (!lock || lock.index !== this.#index) return
        const element = this.#container
        const { scrollProp } = this
        if (Math.abs(element[scrollProp] - lock.offset) > 0.5)
            element[scrollProp] = lock.offset
    }
    #restoreSelectionLock() {
        const lock = this.#selectionLock
        this.#selectionLock = null
        if (!lock || this.scrolled) return
        // Let the browser finish collapsing/updating the selection first;
        // then undo any scroll-into-view offset it may have applied while the
        // finger approached the edge. The lock is the exact aligned page
        // offset from selection start, not a nearest-page guess.
        requestAnimationFrame(() => requestAnimationFrame(() => {
            if (lock.index !== this.#index) return
            const element = this.#container
            const { scrollProp } = this
            if (Math.abs(element[scrollProp] - lock.offset) > 0.5)
                element[scrollProp] = lock.offset
        }))
    }
    #onTouchEnd() {
        const state = this.#touchState
        this.#touchScrolled = false
        if (!state || this.scrolled) return
        if (this.#selectionActive) {
            this.#enforceSelectionLock()
            return
        }

        // XXX: Firefox seems to report scale as 1... sometimes...?
        // at this point I'm basically throwing `requestAnimationFrame` at
        // anything that doesn't work
        requestAnimationFrame(() => {
            if (globalThis.visualViewport.scale === 1)
                this.snap(state.vx, state.vy)
        })
    }
    // allows one to process rects as if they were LTR and horizontal
    #getRectMapper(view = this.#view) {
        if (this.scrolled) {
            const size = view?.element?.getBoundingClientRect?.()[this.sideProp] ?? this.viewSize
            return this.#vertical
                ? ({ left, right }) =>
                    ({ left: size - right, right: size - left })
                : ({ top, bottom }) => ({ left: top, right: bottom })
        }
        const pxSize = this.pages * this.size
        return this.#rtl
            ? ({ left, right }) =>
                ({ left: pxSize - right, right: pxSize - left })
            : this.#vertical
                ? ({ top, bottom }) => ({ left: top, right: bottom })
                : f => f
    }
    async #scrollToRect(rect, reason) {
        if (this.scrolled) {
            // The anchor range can live in a section other than the primary
            // one (near a chapter boundary); measuring against the wrong
            // section pushes the text up or down by the height difference.
            const index = this.#anchorViewIndex ?? this.#primaryIndex
            const view = (this.#views.size ? this.#views.get(index) : null) ?? this.#view
            const localOffset = this.#getRectMapper(view)(rect).left
            const viewOffset = this.#views.size ? this.#getViewOffset(index) : 0
            return this.#scrollTo(viewOffset + localOffset, reason)
        }
        const offset = this.#getRectMapper()(rect).left
        return this.#scrollToPage(Math.floor(offset / this.size) + (this.#rtl ? -1 : 1), reason)
    }
    async #scrollTo(offset, reason, smooth) {
        const element = this.#container
        const { scrollProp, size } = this
        if (element[scrollProp] === offset) {
            this.#scrollBounds = [offset, this.atStart ? 0 : size, this.atEnd ? 0 : size]
            this.#afterScroll(reason)
            return
        }
        // FIXME: vertical-rl only, not -lr
        if (this.scrolled && this.#vertical) offset = -offset
        if ((reason === 'snap' || smooth) && this.hasAttribute('animated')) return animate(
            element[scrollProp], offset, 300, easeOutQuad,
            x => element[scrollProp] = x,
        ).then(() => {
            this.#scrollBounds = [offset, this.atStart ? 0 : size, this.atEnd ? 0 : size]
            this.#afterScroll(reason)
        })
        else {
            element[scrollProp] = offset
            this.#scrollBounds = [offset, this.atStart ? 0 : size, this.atEnd ? 0 : size]
            this.#afterScroll(reason)
        }
    }
    async #scrollToPage(page, reason, smooth) {
        const offset = this.size * (this.#rtl ? -page : page)
        return this.#scrollTo(offset, reason, smooth)
    }
    async scrollToAnchor(anchor, select) {
        return this.#scrollToAnchor(anchor, select ? 'selection' : 'navigation')
    }
    async #scrollToAnchor(anchor, reason = 'anchor') {
        this.#anchor = anchor
        const rects = uncollapse(anchor)?.getClientRects?.()
        // if anchor is an element or a range
        if (rects) {
            // when the start of the range is immediately after a hyphen in the
            // previous column, there is an extra zero width rect in that column
            const rect = Array.from(rects)
                .find(r => r.width > 0 && r.height > 0) || rects[0]
            if (!rect) return
            await this.#scrollToRect(rect, reason)
            return
        }
        // if anchor is a fraction
        if (this.scrolled) {
            const viewOffset = this.#views.size ? this.#getViewOffset(this.#primaryIndex) : 0
            await this.#scrollTo(viewOffset + anchor * this.scrollableSize, reason)
            return
        }
        const { pages } = this
        if (!pages) return
        const textPages = pages - 2
        const newPage = Math.round(anchor * (textPages - 1))
        await this.#scrollToPage(newPage + 1, reason)
    }
    #getVisibleRange() {
        if (this.scrolled) return getVisibleRange(this.#view.document,
            this.start, this.end, this.#getRectMapper())
        const size = this.#rtl ? -this.size : this.size
        return getVisibleRange(this.#view.document,
            this.start - size, this.end - size, this.#getRectMapper())
    }
    #afterScroll(reason) {
        let range
        let index = this.#index
        if (this.scrolled && this.#views.size) {
            if (reason !== 'selection' && reason !== 'navigation' && reason !== 'anchor')
                this.#detectPrimaryView()
            const visible = this.#getContinuousVisibleRange()
            range = visible?.range
            index = visible?.index ?? this.#primaryIndex
            if (visible?.index != null && visible.index !== this.#primaryIndex) {
                this.#primaryIndex = visible.index
                this.#index = visible.index
                this.#view = this.#views.get(visible.index) ?? this.#view
            }
        } else {
            range = this.#getVisibleRange()
        }
        if (!range) return
        this.#lastVisibleRange = range
        // don't set new anchor if relocation was to scroll to anchor
        if (reason !== 'selection' && reason !== 'navigation' && reason !== 'anchor') {
            this.#anchor = range
            this.#anchorViewIndex = this.scrolled ? index : null
        }

        const detail = { reason, range, index }
        if (this.scrolled) {
            detail.fraction = this.#views.size
                ? this.#fractionInContinuousSection(index)
                : this.start / this.scrollableSize
        } else if (this.pages > 0) {
            const { page, pages } = this
            this.#header.style.visibility = page > 1 ? 'visible' : 'hidden'
            detail.fraction = (page - 1) / (pages - 2)
            detail.size = 1 / (pages - 2)
        }
        this.dispatchEvent(new CustomEvent('relocate', { detail }))
        // Deliberate page turns made by checkPointerSelection are aligned
        // positions and become the new selection lock. Native scroll-into-view
        // events (`reason === 'scroll'`) must not overwrite it.
        if (this.#selectionActive && reason !== 'scroll') this.#selectionLock = {
            index,
            offset: this.#container[this.scrollProp],
        }
    }
    async #display(promise) {
        const result = await promise
        if (this.scrolled) return this.#displayContinuous(result)
        const { index, src, anchor, onLoad, select } = result
        this.#index = index
        const hasFocus = this.#view?.document?.hasFocus()
        if (src) {
            const view = this.#createView()
            const afterLoad = doc => {
                if (doc.head) {
                    const $styleBefore = doc.createElement('style')
                    doc.head.prepend($styleBefore)
                    const $style = doc.createElement('style')
                    doc.head.append($style)
                    this.#styleMap.set(doc, [$styleBefore, $style])
                }
                onLoad?.({ doc, index })
            }
            const beforeRender = this.#beforeRender.bind(this)
            await view.load(src, afterLoad, beforeRender)
            this.dispatchEvent(new CustomEvent('create-overlayer', {
                detail: {
                    doc: view.document, index,
                    attach: overlayer => view.overlayer = overlayer,
                },
            }))
            this.#view = view
        }
        try {
            const resolvedAnchor = (typeof anchor === 'function'
                ? anchor(this.#view.document) : anchor) ?? 0
            await this.scrollToAnchor(resolvedAnchor, select)
        } catch (e) {
            // Persisted CFIs can outlive the exact text they point at. A
            // range-resolution failure must not abort navigation (or the
            // initial book open); the nearest safe position is the start of
            // the section that the CFI did resolve to.
            console.warn('Could not resolve navigation anchor; using section start', e)
            await this.scrollToAnchor(0, select)
        }
        if (hasFocus) this.focusView()
    }
    #canGoToIndex(index) {
        return index >= 0 && index <= this.sections.length - 1
    }
    async #goTo({ index, anchor, select}) {
        if (this.scrolled) return this.#displayContinuous({ index, anchor, select })
        if (index === this.#index) await this.#display({ index, anchor, select })
        else {
            const oldIndex = this.#index
            const onLoad = detail => {
                this.sections[oldIndex]?.unload?.()
                this.setStyles(this.#styles)
                this.dispatchEvent(new CustomEvent('load', { detail }))
            }
            await this.#display(Promise.resolve(this.sections[index].load())
                .then(src => ({ index, src, anchor, onLoad, select }))
                .catch(e => {
                    console.warn(e)
                    console.warn(new Error(`Failed to load section ${index}`))
                    return {}
                }))
        }
    }
    async goTo(target) {
        if (this.#locked) return
        const resolved = await target
        if (this.#canGoToIndex(resolved.index)) return this.#goTo(resolved)
    }
    #scrollPrev(distance) {
        if (!this.#view) return true
        if (this.scrolled) return this.#continuousScrollStep(-1, distance)
        if (this.atStart) return
        const page = this.page - 1
        return this.#scrollToPage(page, 'page', true).then(() => page <= 0)
    }
    #scrollNext(distance) {
        if (!this.#view) return true
        if (this.scrolled) return this.#continuousScrollStep(1, distance)
        if (this.atEnd) return
        const page = this.page + 1
        const pages = this.pages
        return this.#scrollToPage(page, 'page', true).then(() => page >= pages - 1)
    }
    get atStart() {
        if (this.scrolled && this.#views.size) {
            const first = [...this.#views.keys()].sort((a, b) => a - b)[0] ?? this.#primaryIndex
            return this.#adjacentIndex(-1, first) == null && this.#continuousPosition() <= 1
        }
        return this.#adjacentIndex(-1) == null && this.page <= 1
    }
    get atEnd() {
        if (this.scrolled && this.#views.size) {
            const sorted = [...this.#views.keys()].sort((a, b) => a - b)
            const last = sorted[sorted.length - 1] ?? this.#primaryIndex
            return this.#adjacentIndex(1, last) == null
                && this.#continuousPosition() >= this.maxReachableStart - 1
        }
        return this.#adjacentIndex(1) == null && this.page >= this.pages - 2
    }
    #adjacentIndex(dir, fromIndex = this.#index) {
        for (let index = fromIndex + dir; this.#canGoToIndex(index); index += dir)
            if (this.sections[index]?.linear !== 'no') return index
    }
    async #turnPage(dir, distance) {
        if (this.#locked) return
        this.#locked = true
        const prev = dir === -1
        const shouldGo = await (prev ? this.#scrollPrev(distance) : this.#scrollNext(distance))
        if (!this.scrolled && shouldGo) await this.#goTo({
            index: this.#adjacentIndex(dir),
            anchor: prev ? () => 1 : () => 0,
        })
        if (shouldGo || !this.hasAttribute('animated')) await wait(100)
        this.#locked = false
    }
    prev(distance) {
        return this.#turnPage(-1, distance)
    }
    next(distance) {
        return this.#turnPage(1, distance)
    }
    prevSection() {
        return this.goTo({ index: this.#adjacentIndex(-1) })
    }
    nextSection() {
        return this.goTo({ index: this.#adjacentIndex(1) })
    }
    firstSection() {
        const index = this.sections.findIndex(section => section.linear !== 'no')
        return this.goTo({ index })
    }
    lastSection() {
        const index = this.sections.findLastIndex(section => section.linear !== 'no')
        return this.goTo({ index })
    }
    getContents() {
        if (this.scrolled && this.#views.size) {
            const contents = []
            for (const [index, view] of [...this.#views.entries()].sort(([a], [b]) => a - b)) {
                if (view.moodRendered && view.document?.body) contents.push({
                    index,
                    overlayer: view.overlayer,
                    doc: view.document,
                })
            }
            return contents
        }
        if (this.#view) return [{
            index: this.#index,
            overlayer: this.#view.overlayer,
            doc: this.#view.document,
        }]
        return []
    }
    setStyles(styles) {
        this.#styles = styles
        const views = this.scrolled && this.#views.size
            ? [...this.#views.values()] : this.#view ? [this.#view] : []
        for (const view of views) {
            const $$styles = this.#styleMap.get(view.document)
            if ($$styles) {
                const [$beforeStyle, $style] = $$styles
                if (Array.isArray(styles)) {
                    const [beforeStyle, style] = styles
                    $beforeStyle.textContent = beforeStyle
                    $style.textContent = style
                } else $style.textContent = styles
            }
            // needed because the resize observer doesn't work in Firefox
            view.document?.fonts?.ready?.then(() => view.expand())
        }

        // NOTE: needs `requestAnimationFrame` in Chromium
        if (this.#view?.document) requestAnimationFrame(() =>
            this.#background.style.background = getBackground(this.#view.document))
    }
    focusView() {
        this.#view?.document?.defaultView?.focus()
    }
    destroy() {
        this.#observer.unobserve(this)
        this.#continuousGeneration++
        if (this.#views.size) {
            for (const index of [...this.#views.keys()]) this.#releaseContinuousView(index)
        } else {
            this.#view?.destroy?.()
            this.sections[this.#index]?.unload?.()
        }
        this.#view = null
        this.#mediaQuery.removeEventListener('change', this.#mediaQueryListener)
    }
}

customElements.define('foliate-paginator', Paginator)
