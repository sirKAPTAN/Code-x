// Döküman sayfası: bare URL'leri linkle, iç linkleri düzelt
(function () {
    'use strict';

    var content = document.querySelector('.doc-content');
    if (!content) return;

    var pageMap = {
        'SiberGuvenlik.md': 'siber-guvenlik.html',
        'Wsl_Uzerinde_Kali.md': 'wsl-uzerinde-kali.html',
        'Docker_Uzerinde_Kali.md': 'docker-uzerinde-kali.html',
        'Distrobox_Ile_Kali.md': 'distrobox-ile-kali.html',
        'Network_Baslangic.md': 'network-baslangic.html',
        'CV_Challenge.md': 'cv-challenge.html',
        'yazilim.md': 'yazilim.html',
        'BaglantilarVeBilgiler.md': 'baglantilar-ve-bilgiler.html',
        'README.md': 'readme.html'
    };

    function isInsideAnchor(node) {
        var p = node.parentElement;
        while (p && p !== content) {
            if (p.tagName === 'A') return true;
            p = p.parentElement;
        }
        return false;
    }

    function linkifyNode(node) {
        if (node.nodeType !== Node.TEXT_NODE || !node.textContent.trim()) return;
        if (isInsideAnchor(node)) return;

        var text = node.textContent;
        var parts = text.split(/(https?:\/\/[^\s<>"']+)/g);
        if (parts.length <= 1) return;

        var frag = document.createDocumentFragment();
        parts.forEach(function (part) {
            if (/^https?:\/\//.test(part)) {
                var a = document.createElement('a');
                a.href = part;
                a.target = '_blank';
                a.rel = 'noopener noreferrer';
                a.textContent = part;
                frag.appendChild(a);
            } else if (part) {
                frag.appendChild(document.createTextNode(part));
            }
        });
        node.parentNode.replaceChild(frag, node);
    }

    var walker = document.createTreeWalker(content, NodeFilter.SHOW_TEXT, null, false);
    var textNodes = [];
    while (walker.nextNode()) textNodes.push(walker.currentNode);
    textNodes.forEach(linkifyNode);

    content.querySelectorAll('a[href]').forEach(function (a) {
        var href = a.getAttribute('href') || '';

        Object.keys(pageMap).forEach(function (md) {
            if (href.indexOf(md) !== -1) {
                a.setAttribute('href', pageMap[md] + (href.indexOf('#') > -1 ? href.substring(href.indexOf('#')) : ''));
            }
        });

        if (href.indexOf('.md') !== -1) {
            var base = href.split('/').pop().split('#')[0];
            if (pageMap[base]) {
                var hash = href.indexOf('#') > -1 ? href.substring(href.indexOf('#')) : '';
                a.setAttribute('href', pageMap[base] + hash);
            }
        }

        href = a.getAttribute('href');
        if (!href || href.charAt(0) === '#') return;
        if (href.indexOf('.html') !== -1 && href.indexOf('http') !== 0) return;
        if (href.indexOf('index.html') !== -1) return;
        if (href.indexOf('http') === 0 || href.indexOf('//') === 0) {
            a.target = '_blank';
            a.rel = 'noopener noreferrer';
        }
    });
})();
