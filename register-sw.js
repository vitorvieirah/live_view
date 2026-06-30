if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
        navigator.serviceWorker.register('/service-worker.js')
            .then(reg => console.log('PWA: Service Worker registrado!'))
            .catch(err => console.log('PWA: Falha no registro', err));
    });
}