// Navigation — animasyonsuz, optimize
document.addEventListener('DOMContentLoaded', function () {
    var navLinks = document.querySelectorAll('.nav-link');
    var sections = document.querySelectorAll('.section');
    var cards = document.querySelectorAll('.card[data-section]');

    navLinks.forEach(function (link) {
        link.addEventListener('click', function (e) {
            e.preventDefault();
            navLinks.forEach(function (l) { l.classList.remove('active'); });
            sections.forEach(function (s) { s.classList.remove('active'); });
            this.classList.add('active');
            var targetId = this.getAttribute('href').substring(1);
            var targetSection = document.getElementById(targetId);
            if (targetSection) {
                targetSection.classList.add('active');
                window.scrollTo(0, 0);
            }
        });
    });

    cards.forEach(function (card) {
        card.addEventListener('click', function () {
            var targetSection = this.getAttribute('data-section');
            var targetNavLink = document.querySelector('.nav-link[href="#' + targetSection + '"]');
            if (targetNavLink) targetNavLink.click();
        });
    });

    // Döküman linkleri aynı sekmede styled HTML sayfaya gitsin
    document.querySelectorAll('a.doc-open').forEach(function (a) {
        a.removeAttribute('target');
    });

    document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') {
            var homeLink = document.querySelector('.nav-link[href="#ana-sayfa"]');
            if (homeLink) homeLink.click();
        }
    });
});
