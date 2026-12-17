importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyA0OBcHfV9WcZGcU5j4O6BrGbM-q8RdaXQ',
  authDomain: 'rootie-app.firebaseapp.com',
  projectId: 'rootie-app',
  storageBucket: 'rootie-app.firebasestorage.app',
  messagingSenderId: '690037676275',
  appId: '1:690037676275:web:4044f641fb9758ed283f86',
});

// Pesan berformat "notification" ditampilkan otomatis oleh browser
// saat tab tidak aktif, jadi tidak perlu showNotification manual.
firebase.messaging();