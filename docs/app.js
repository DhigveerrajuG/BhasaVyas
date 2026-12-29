(function () {
  var trustedPrefix = 'https://github.com/DhigveerrajuG/BhasaVyas/';
  var samples = {
    kn: { n: 'ನಮಸ್ಕಾರ, ಹೇಗಿದ್ದೀರಾ?', t: 'Namaskara, hegiddira?', m: 'Hello, how are you?' },
    hi: { n: 'नमस्ते, आप कैसे हैं?', t: 'Namaste, aap kaise hain?', m: 'Hello, how are you?' },
    ta: { n: 'வணக்கம், எப்படி இருக்கிறீர்கள்?', t: 'Vanakkam, eppadi irukkireergal?', m: 'Hello, how are you?' },
    ml: { n: 'നമസ്കാരം, സുഖമാണോ?', t: 'Namaskaram, sughamaano?', m: 'Hello, are you well?' },
    te: { n: 'నమస్కారం, ఎలా ఉన్నారు?', t: 'Namaskaram, ela unnaru?', m: 'Hello, how are you?' }
  };

  var pills = document.querySelectorAll('.lang-pill[data-lang]');
  pills.forEach(function (btn) {
    btn.addEventListener('click', function () {
      var key = btn.getAttribute('data-lang');
      var item = samples[key];
      if (!item) return;
      pills.forEach(function (p) { p.setAttribute('aria-pressed', String(p === btn)); });
      document.getElementById('preview-native').textContent = item.n;
      document.getElementById('preview-translit').textContent = item.t;
      document.getElementById('preview-meaning').textContent = item.m;
    });
  });

  var ua = navigator.userAgent || '';
  var notice = document.getElementById('device-notice');
  if (/iPhone|iPad|iPod/i.test(ua)) {
    notice.style.display = 'block';
    notice.textContent = 'You are viewing this page on iOS. BhasaVyas currently supports Android 6.0+ only—an iOS build is not yet published.';
  } else if (!/Android/i.test(ua)) {
    notice.style.display = 'block';
    notice.textContent = 'You are on a desktop/non-Android device. Download the APK below to transfer it to your Android phone, or open this page directly on Android.';
  }

  fetch('https://api.github.com/repos/DhigveerrajuG/BhasaVyas/releases/latest')
    .then(function (r) { return r.ok ? r.json() : null; })
    .then(function (data) {
      if (!data || !data.tag_name) return;
      var badge = document.getElementById('version-badge');
      var dlBtn = document.getElementById('download-btn');
      var cardBtn = document.getElementById('android-card-btn');
      var notesBtn = document.getElementById('release-notes-btn');
      var checksumRow = document.getElementById('checksum-row');
      var checksumLink = document.getElementById('checksum-link');

      badge.textContent = 'Android APK • ' + data.tag_name;
      if (data.html_url && data.html_url.indexOf(trustedPrefix) === 0) {
        notesBtn.href = data.html_url;
      }

      var assets = data.assets || [];
      var apk = assets.find(function (a) {
        return a.name && a.name.indexOf('BhasaVyas-') === 0 && a.name.endsWith('.apk') &&
          a.browser_download_url && a.browser_download_url.indexOf(trustedPrefix) === 0;
      }) || assets.find(function (a) {
        return a.name && a.name.endsWith('.apk') &&
          a.browser_download_url && a.browser_download_url.indexOf(trustedPrefix) === 0;
      });
      if (apk) {
        dlBtn.href = apk.browser_download_url;
        cardBtn.href = apk.browser_download_url;
      }

      var checksum = assets.find(function (a) {
        return a.name === 'SHA256SUMS.txt' &&
          a.browser_download_url && a.browser_download_url.indexOf(trustedPrefix) === 0;
      });
      if (checksum && checksumRow && checksumLink) {
        checksumLink.href = checksum.browser_download_url;
        checksumRow.style.display = 'block';
      }
    })
    .catch(function () {});
})();
