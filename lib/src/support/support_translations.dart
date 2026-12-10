// Built-in texts of the support chat, one row per language, in the order of
// the SupportStrings constructor: title, welcomeTitle, welcomeText,
// messageHint, sending, sent, notDelivered, retry, viewOffer, rateApp,
// openLink, offerUnavailable, blocked, loadFailed, photoFailed, team.
//
// Keys are a language code, or language_Script for Traditional Chinese.
const Map<String, List<String>> supportTranslations = {
  'ar': [
    'الدعم', 'كيف يمكننا مساعدتك؟', 'أرسل لنا رسالة وسنرد عليك هنا.', 'رسالة', 'جارٍ الإرسال', 'تم الإرسال',
    'لم يتم التسليم', 'إعادة المحاولة', 'عرض العرض', 'قيّم التطبيق', 'فتح', 'لم يعد متاحًا',
    'لم يعد بإمكانك إرسال رسائل هنا.', 'تعذر تحميل الرسائل. تحقق من اتصالك.', 'تعذر تحميل هذه الصورة.', 'الدعم',
  ],
  'ca': [
    'Suport', 'Com et podem ajudar?', "Envia'ns un missatge i et respondrem aquí.", 'Missatge', 'Enviant', 'Enviat',
    'No lliurat', 'Torna-ho a provar', "Veure l'oferta", "Valora l'app", 'Obre', 'Ja no està disponible',
    'Ja no pots enviar missatges aquí.', "No s'han pogut carregar els missatges. Comprova la connexió.",
    "No s'ha pogut carregar aquesta foto.", 'Suport',
  ],
  'cs': [
    'Podpora', 'Jak vám můžeme pomoci?', 'Napište nám a odpovíme vám zde.', 'Zpráva', 'Odesílání', 'Odesláno',
    'Nedoručeno', 'Zkusit znovu', 'Zobrazit nabídku', 'Ohodnotit aplikaci', 'Otevřít', 'Již není k dispozici',
    'Zde již nemůžete posílat zprávy.', 'Zprávy se nepodařilo načíst. Zkontrolujte připojení.',
    'Tuto fotku se nepodařilo načíst.', 'Podpora',
  ],
  'da': [
    'Support', 'Hvordan kan vi hjælpe?', 'Send os en besked, så svarer vi her.', 'Besked', 'Sender', 'Sendt',
    'Ikke leveret', 'Prøv igen', 'Se tilbud', 'Bedøm appen', 'Åbn', 'Ikke længere tilgængeligt',
    'Du kan ikke længere sende beskeder her.', 'Kunne ikke hente beskeder. Tjek din forbindelse.',
    'Kunne ikke hente dette billede.', 'Support',
  ],
  'de': [
    'Support', 'Wie können wir helfen?', 'Schreib uns eine Nachricht, wir antworten hier.', 'Nachricht', 'Wird gesendet',
    'Gesendet', 'Nicht zugestellt', 'Erneut versuchen', 'Angebot ansehen', 'App bewerten', 'Öffnen',
    'Nicht mehr verfügbar', 'Du kannst hier keine Nachrichten mehr senden.',
    'Nachrichten konnten nicht geladen werden. Prüfe deine Verbindung.', 'Dieses Foto konnte nicht geladen werden.',
    'Support',
  ],
  'el': [
    'Υποστήριξη', 'Πώς μπορούμε να βοηθήσουμε;', 'Στείλτε μας ένα μήνυμα και θα απαντήσουμε εδώ.', 'Μήνυμα',
    'Αποστολή', 'Στάλθηκε', 'Δεν παραδόθηκε', 'Επανάληψη', 'Δείτε την προσφορά', 'Βαθμολογήστε την εφαρμογή',
    'Άνοιγμα', 'Δεν είναι πλέον διαθέσιμο', 'Δεν μπορείτε πλέον να στέλνετε μηνύματα εδώ.',
    'Δεν ήταν δυνατή η φόρτωση των μηνυμάτων. Ελέγξτε τη σύνδεσή σας.',
    'Δεν ήταν δυνατή η φόρτωση αυτής της φωτογραφίας.', 'Υποστήριξη',
  ],
  'es': [
    'Soporte', '¿Cómo podemos ayudarte?', 'Envíanos un mensaje y te responderemos aquí.', 'Mensaje', 'Enviando',
    'Enviado', 'No entregado', 'Reintentar', 'Ver oferta', 'Valorar la app', 'Abrir', 'Ya no está disponible',
    'Ya no puedes enviar mensajes aquí.', 'No se pudieron cargar los mensajes. Revisa tu conexión.',
    'No se pudo cargar esta foto.', 'Soporte',
  ],
  'fi': [
    'Tuki', 'Miten voimme auttaa?', 'Lähetä meille viesti, niin vastaamme tässä.', 'Viesti', 'Lähetetään',
    'Lähetetty', 'Ei toimitettu', 'Yritä uudelleen', 'Katso tarjous', 'Arvioi sovellus', 'Avaa',
    'Ei enää saatavilla', 'Et voi enää lähettää viestejä tässä.', 'Viestien lataus epäonnistui. Tarkista yhteytesi.',
    'Kuvan lataus epäonnistui.', 'Tuki',
  ],
  'fr': [
    'Assistance', 'Comment pouvons-nous vous aider ?', 'Envoyez-nous un message et nous vous répondrons ici.',
    'Message', 'Envoi', 'Envoyé', 'Non distribué', 'Réessayer', "Voir l'offre", "Noter l'app", 'Ouvrir',
    "N'est plus disponible", 'Vous ne pouvez plus envoyer de messages ici.',
    'Impossible de charger les messages. Vérifiez votre connexion.', 'Impossible de charger cette photo.',
    'Assistance',
  ],
  'he': [
    'תמיכה', 'איך אפשר לעזור?', 'שלחו לנו הודעה ונענה כאן.', 'הודעה', 'שולח', 'נשלח', 'לא נמסר', 'נסו שוב',
    'הצג הצעה', 'דרגו את האפליקציה', 'פתח', 'כבר לא זמין', 'לא ניתן עוד לשלוח הודעות כאן.',
    'לא ניתן לטעון הודעות. בדקו את החיבור.', 'לא ניתן לטעון את התמונה.', 'תמיכה',
  ],
  'hi': [
    'सहायता', 'हम कैसे मदद कर सकते हैं?', 'हमें संदेश भेजें, हम यहीं जवाब देंगे।', 'संदेश', 'भेजा जा रहा है', 'भेजा गया',
    'डिलीवर नहीं हुआ', 'फिर कोशिश करें', 'ऑफ़र देखें', 'ऐप को रेट करें', 'खोलें', 'अब उपलब्ध नहीं है',
    'अब आप यहां संदेश नहीं भेज सकते।', 'संदेश लोड नहीं हो सके। अपना कनेक्शन जांचें।', 'यह फ़ोटो लोड नहीं हो सकी।', 'सहायता',
  ],
  'hr': [
    'Podrška', 'Kako vam možemo pomoći?', 'Pošaljite nam poruku i odgovorit ćemo ovdje.', 'Poruka', 'Slanje',
    'Poslano', 'Nije isporučeno', 'Pokušaj ponovno', 'Pogledaj ponudu', 'Ocijeni aplikaciju', 'Otvori',
    'Više nije dostupno', 'Ovdje više ne možete slati poruke.', 'Poruke se nisu učitale. Provjerite vezu.',
    'Fotografija se nije učitala.', 'Podrška',
  ],
  'hu': [
    'Ügyfélszolgálat', 'Miben segíthetünk?', 'Írj nekünk, és itt válaszolunk.', 'Üzenet', 'Küldés', 'Elküldve',
    'Nem kézbesítve', 'Újra', 'Ajánlat megtekintése', 'Értékeld az appot', 'Megnyitás', 'Már nem érhető el',
    'Itt már nem küldhetsz üzenetet.', 'Nem sikerült betölteni az üzeneteket. Ellenőrizd a kapcsolatot.',
    'Nem sikerült betölteni a fotót.', 'Ügyfélszolgálat',
  ],
  'id': [
    'Bantuan', 'Ada yang bisa kami bantu?', 'Kirim pesan dan kami akan membalas di sini.', 'Pesan', 'Mengirim',
    'Terkirim', 'Tidak terkirim', 'Coba lagi', 'Lihat penawaran', 'Beri nilai aplikasi', 'Buka',
    'Tidak lagi tersedia', 'Anda tidak dapat lagi mengirim pesan di sini.',
    'Tidak dapat memuat pesan. Periksa koneksi Anda.', 'Tidak dapat memuat foto ini.', 'Bantuan',
  ],
  'it': [
    'Assistenza', 'Come possiamo aiutarti?', 'Scrivici un messaggio e ti risponderemo qui.', 'Messaggio', 'Invio',
    'Inviato', 'Non consegnato', 'Riprova', "Vedi l'offerta", "Valuta l'app", 'Apri', 'Non più disponibile',
    'Non puoi più inviare messaggi qui.', 'Impossibile caricare i messaggi. Controlla la connessione.',
    'Impossibile caricare questa foto.', 'Assistenza',
  ],
  'ja': [
    'サポート', 'どのようなご用件ですか？', 'メッセージをお送りください。こちらで返信します。', 'メッセージ', '送信中', '送信済み', '未配信',
    '再試行', 'オファーを見る', 'アプリを評価', '開く', '現在は利用できません', 'ここではメッセージを送信できなくなりました。',
    'メッセージを読み込めませんでした。接続を確認してください。', 'この写真を読み込めませんでした。', 'サポート',
  ],
  'ko': [
    '지원', '무엇을 도와드릴까요?', '메시지를 보내주시면 여기에서 답변드립니다.', '메시지', '보내는 중', '보냄', '전송되지 않음', '다시 시도',
    '혜택 보기', '앱 평가하기', '열기', '더 이상 이용할 수 없음', '더 이상 여기에서 메시지를 보낼 수 없습니다.',
    '메시지를 불러오지 못했습니다. 연결을 확인하세요.', '사진을 불러오지 못했습니다.', '지원',
  ],
  'ms': [
    'Sokongan', 'Bagaimana kami boleh membantu?', 'Hantar mesej dan kami akan membalas di sini.', 'Mesej',
    'Menghantar', 'Dihantar', 'Tidak dihantar', 'Cuba lagi', 'Lihat tawaran', 'Nilaikan aplikasi', 'Buka',
    'Tidak lagi tersedia', 'Anda tidak lagi boleh menghantar mesej di sini.',
    'Tidak dapat memuatkan mesej. Semak sambungan anda.', 'Tidak dapat memuatkan foto ini.', 'Sokongan',
  ],
  'nb': [
    'Støtte', 'Hvordan kan vi hjelpe?', 'Send oss en melding, så svarer vi her.', 'Melding', 'Sender', 'Sendt',
    'Ikke levert', 'Prøv igjen', 'Se tilbud', 'Vurder appen', 'Åpne', 'Ikke lenger tilgjengelig',
    'Du kan ikke lenger sende meldinger her.', 'Kunne ikke laste meldinger. Sjekk tilkoblingen.',
    'Kunne ikke laste dette bildet.', 'Støtte',
  ],
  'nl': [
    'Support', 'Hoe kunnen we helpen?', 'Stuur ons een bericht en we antwoorden hier.', 'Bericht', 'Verzenden',
    'Verzonden', 'Niet afgeleverd', 'Opnieuw', 'Bekijk aanbieding', 'Beoordeel de app', 'Openen',
    'Niet meer beschikbaar', 'Je kunt hier geen berichten meer sturen.',
    'Berichten laden is mislukt. Controleer je verbinding.', 'Deze foto kon niet worden geladen.', 'Support',
  ],
  'pl': [
    'Pomoc', 'Jak możemy pomóc?', 'Napisz do nas, odpowiemy tutaj.', 'Wiadomość', 'Wysyłanie', 'Wysłano',
    'Nie dostarczono', 'Ponów', 'Zobacz ofertę', 'Oceń aplikację', 'Otwórz', 'Już niedostępne',
    'Nie możesz już wysyłać tu wiadomości.', 'Nie udało się wczytać wiadomości. Sprawdź połączenie.',
    'Nie udało się wczytać zdjęcia.', 'Pomoc',
  ],
  'pt': [
    'Suporte', 'Como podemos ajudar?', 'Envie uma mensagem e responderemos aqui.', 'Mensagem', 'Enviando',
    'Enviado', 'Não entregue', 'Tentar de novo', 'Ver oferta', 'Avaliar o app', 'Abrir', 'Não está mais disponível',
    'Você não pode mais enviar mensagens aqui.', 'Não foi possível carregar as mensagens. Verifique sua conexão.',
    'Não foi possível carregar esta foto.', 'Suporte',
  ],
  'ro': [
    'Asistență', 'Cu ce te putem ajuta?', 'Trimite-ne un mesaj și îți răspundem aici.', 'Mesaj', 'Se trimite',
    'Trimis', 'Nelivrat', 'Reîncearcă', 'Vezi oferta', 'Evaluează aplicația', 'Deschide', 'Nu mai este disponibil',
    'Nu mai poți trimite mesaje aici.', 'Mesajele nu au putut fi încărcate. Verifică conexiunea.',
    'Fotografia nu a putut fi încărcată.', 'Asistență',
  ],
  'ru': [
    'Поддержка', 'Чем мы можем помочь?', 'Напишите нам, и мы ответим здесь.', 'Сообщение', 'Отправка',
    'Отправлено', 'Не доставлено', 'Повторить', 'Посмотреть предложение', 'Оценить приложение', 'Открыть',
    'Больше недоступно', 'Вы больше не можете отправлять сюда сообщения.',
    'Не удалось загрузить сообщения. Проверьте соединение.', 'Не удалось загрузить фото.', 'Поддержка',
  ],
  'sk': [
    'Podpora', 'Ako vám môžeme pomôcť?', 'Napíšte nám a odpovieme vám tu.', 'Správa', 'Odosiela sa', 'Odoslané',
    'Nedoručené', 'Skúsiť znova', 'Zobraziť ponuku', 'Ohodnotiť aplikáciu', 'Otvoriť', 'Už nie je k dispozícii',
    'Tu už nemôžete posielať správy.', 'Správy sa nepodarilo načítať. Skontrolujte pripojenie.',
    'Túto fotku sa nepodarilo načítať.', 'Podpora',
  ],
  'sv': [
    'Support', 'Hur kan vi hjälpa till?', 'Skicka ett meddelande så svarar vi här.', 'Meddelande', 'Skickar',
    'Skickat', 'Inte levererat', 'Försök igen', 'Visa erbjudande', 'Betygsätt appen', 'Öppna',
    'Inte längre tillgängligt', 'Du kan inte längre skicka meddelanden här.',
    'Det gick inte att läsa in meddelanden. Kontrollera anslutningen.', 'Det gick inte att läsa in bilden.',
    'Support',
  ],
  'th': [
    'ฝ่ายช่วยเหลือ', 'ให้เราช่วยอะไรได้บ้าง', 'ส่งข้อความถึงเรา แล้วเราจะตอบกลับที่นี่', 'ข้อความ', 'กำลังส่ง', 'ส่งแล้ว', 'ส่งไม่สำเร็จ',
    'ลองอีกครั้ง', 'ดูข้อเสนอ', 'ให้คะแนนแอป', 'เปิด', 'ไม่มีให้ใช้แล้ว', 'คุณไม่สามารถส่งข้อความที่นี่ได้อีก',
    'โหลดข้อความไม่ได้ โปรดตรวจสอบการเชื่อมต่อ', 'โหลดรูปนี้ไม่ได้', 'ฝ่ายช่วยเหลือ',
  ],
  'tr': [
    'Destek', 'Nasıl yardımcı olabiliriz?', 'Bize mesaj gönderin, buradan yanıtlayalım.', 'Mesaj', 'Gönderiliyor',
    'Gönderildi', 'İletilemedi', 'Tekrar dene', 'Teklifi gör', 'Uygulamayı değerlendir', 'Aç', 'Artık mevcut değil',
    'Artık buradan mesaj gönderemezsiniz.', 'Mesajlar yüklenemedi. Bağlantınızı kontrol edin.',
    'Bu fotoğraf yüklenemedi.', 'Destek',
  ],
  'uk': [
    'Підтримка', 'Чим ми можемо допомогти?', 'Напишіть нам, і ми відповімо тут.', 'Повідомлення', 'Надсилання',
    'Надіслано', 'Не доставлено', 'Повторити', 'Переглянути пропозицію', 'Оцінити застосунок', 'Відкрити',
    'Більше недоступно', 'Ви більше не можете надсилати сюди повідомлення.',
    "Не вдалося завантажити повідомлення. Перевірте з'єднання.", 'Не вдалося завантажити фото.', 'Підтримка',
  ],
  'vi': [
    'Hỗ trợ', 'Chúng tôi có thể giúp gì?', 'Hãy gửi tin nhắn, chúng tôi sẽ trả lời tại đây.', 'Tin nhắn', 'Đang gửi',
    'Đã gửi', 'Chưa gửi được', 'Thử lại', 'Xem ưu đãi', 'Đánh giá ứng dụng', 'Mở', 'Không còn khả dụng',
    'Bạn không thể gửi tin nhắn tại đây nữa.', 'Không tải được tin nhắn. Hãy kiểm tra kết nối.',
    'Không tải được ảnh này.', 'Hỗ trợ',
  ],
  'zh': [
    '支持', '需要什么帮助？', '给我们发消息，我们会在这里回复。', '消息', '发送中', '已发送', '未送达', '重试', '查看优惠', '给应用评分', '打开',
    '已不可用', '你无法再在此发送消息。', '无法加载消息，请检查网络连接。', '无法加载这张照片。', '支持',
  ],
  'zh_Hant': [
    '支援', '需要什麼協助？', '傳訊息給我們，我們會在這裡回覆。', '訊息', '傳送中', '已傳送', '未送達', '重試', '查看優惠', '為 App 評分', '開啟',
    '已無法使用', '你無法再在此傳送訊息。', '無法載入訊息，請檢查網路連線。', '無法載入這張照片。', '支援',
  ],
};
