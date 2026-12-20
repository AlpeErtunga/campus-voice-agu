import '../../features/feed/domain/models/forum_message.dart';

enum AppLanguage {
  en('en', 'English'),
  tr('tr', 'Türkçe');

  final String code;
  final String displayName;

  const AppLanguage(this.code, this.displayName);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (lang) => lang.code == code,
      orElse: () => AppLanguage.en,
    );
  }
}

class AppStrings {
  final AppLanguage language;

  const AppStrings(this.language);

  bool get isTr => language == AppLanguage.tr;

  // App & Navigation
  String get appTitle => 'Campus Voice';
  String get home => isTr ? 'Ana Sayfa' : 'Home';
  String get settings => isTr ? 'Ayarlar' : 'Settings';

  // Login Screen
  String get loginWelcome => 'Campus Voice';
  String get loginSubtitle => isTr
      ? 'AGÜ kampüs öneri ve tartışmalarına katılmak için giriş yap.'
      : 'Sign in to join AGÜ campus suggestions and discussions.';
  String get nicknameLabel =>
      isTr ? 'Takma Ad (Opsiyonel)' : 'Nickname (Optional)';
  String get nicknameHint =>
      isTr ? 'örn. u/AGU_Ogrenci veya boş bırak' : 'e.g. u/AGU_Student or blank';
  String get aguLoginTitle =>
      isTr ? 'AGÜ Öğrenci / Mensup Girişi' : 'AGÜ Student / Member Sign In';
  String get aguEmailLabel =>
      isTr ? 'AGÜ E-posta Adresi' : 'AGÜ Email Address';
  String get aguEmailHint => 'ad.soyad@agu.edu.tr';
  String get invalidAguEmail => isTr
      ? 'Lütfen geçerli bir @agu.edu.tr veya @ogr.agu.edu.tr e-posta adresi girin.'
      : 'Please enter a valid @agu.edu.tr or @ogr.agu.edu.tr email address.';
  String get sendOtpButton =>
      isTr ? 'Giriş Linki Gönder' : 'Send Sign-In Link';
  String get resendOtpButton => isTr ? 'Linki Tekrar Gönder' : 'Resend Link';
  String get otpSentMessage => isTr
      ? 'Giriş linki e-postana gönderildi! Mailindeki bağlantıya tıklayarak giriş yapabilirsin.'
      : 'Sign-in link sent! Click the link in your email to sign in automatically.';
  String get magicLinkSentHint => isTr
      ? 'E-posta kutunu (ve gereksiz/spam klasörünü) kontrol et. Gelen linke tıkladığında Campus Voice otomatik olarak açılacaktır.'
      : 'Check your inbox (and spam folder). Click the sign-in link and Campus Voice will log you in automatically.';
  String get otpCodeLabel =>
      isTr ? '6 Haneli Doğrulama Kodu' : '6-Digit Verification Code';
  String get otpCodeHint => '123456';
  String get invalidOtpCode => isTr
      ? 'Lütfen e-postana gelen 6 haneli kodu gir.'
      : 'Please enter the 6-digit code sent to your email.';
  String get verifyAndLoginButton =>
      isTr ? 'Doğrula ve Giriş Yap' : 'Verify & Sign In';
  String get quickDemoTitle =>
      isTr ? 'Hızlı Anonim / Demo Girişi' : 'Quick Anonymous / Demo Sign In';
  String get quickDemoButton =>
      isTr ? 'Hızlı Anonim / Demo Giriş Yap' : 'Continue as Anonymous / Demo';
  String get quickDemoReadOnlySubtitle => isTr
      ? 'Sadece okuma modu (paylaşım ve oylama için @agu.edu.tr gerekir)'
      : 'Read-only preview mode (@agu.edu.tr required to post or vote)';
  String get rulesLinkText => isTr
      ? 'Topluluk Kurallarını ve Gizlilik İlkelerini'
      : 'Community Guidelines and Privacy Policy';
  String get rulesPrefixText => isTr ? '' : 'I have read the ';
  String get rulesSuffixText => isTr
      ? ' okudum; hakaret, nefret söylemi ve kişisel veri paylaşımı yapmayacağımı kabul ediyorum.'
      : '; I agree not to post hate speech, harassment, or personal data.';
  String get rulesDialogTitle => isTr
      ? 'Topluluk Kuralları ve Gizlilik İlkeleri'
      : 'Community Guidelines & Privacy Policy';
  String get rulesDialogBody => isTr
      ? '• Yapıcı Kampüs İletişimi: Eleştiri ve öneriler kampüs yaşamını iyileştirmeye yönelik, saygılı ve çözüm odaklı olmalıdır.\n\n'
          '• 5651 & KVKK Uyumu: Hakaret, tehdit, nefret söylemi, suç teşkil eden paylaşımlar ve üçüncü kişilere ait kişisel verilerin (telefon, T.C. kimlik, fotoğraf vb.) paylaşılması yasaktır.\n\n'
          '• Anonimlik Sınırları: Takma adınızla özgürce paylaşım yapabilirsiniz; ancak topluluk kurallarını ihlal eden içerikler moderasyon tarafından kaldırılabilir ve ilgili hesap erişimi kısıtlanabilir.'
      : '• Constructive Campus Communication: Feedback and suggestions should remain respectful, solution-oriented, and focused on improving campus life.\n\n'
          '• Law 5651 & KVKK Compliance: Harassment, hate speech, threats, unlawful content, and sharing others\' personal data (phone numbers, IDs, private photos, etc.) are strictly prohibited.\n\n'
          '• Boundaries of Anonymity: You can share freely under a nickname, but content violating community guidelines may be removed by moderators and offending accounts may be restricted.';
  String get understood => isTr ? 'Anladım' : 'Got it';
  String get howAnonymousTitle =>
      isTr ? 'Nasıl Anonim Kalıyorsunuz?' : 'How Do You Stay Anonymous?';
  String get howAnonymousBody => isTr
      ? 'Kurumsal @agu.edu.tr e-posta adresiniz yalnızca AGÜ mensubu olduğunuzu doğrulamak için kullanılır. E-posta adresiniz hiçbir gönderi, yorum veya profil kaydıyla eşleştirilmez, profil tablosuna yazılmaz ve 3. taraflarla paylaşılmaz.'
      : 'Your institutional @agu.edu.tr email is used solely to verify AGÜ membership. It is never stored in your profile, never linked to any post or comment, and never shared with third parties.';
  String get accountBannedMessage => isTr
      ? 'Hesabınızın Campus Voice erişimi topluluk kuralları gereği kısıtlanmıştır.'
      : 'Your access to Campus Voice has been restricted under community guidelines.';
  String get adminBadge => 'ADMIN';
  String get verifiedAguBadge => isTr ? 'AGÜ Doğrulanmış' : 'AGÜ Verified';
  String get verifiedAguShort => 'AGÜ';
  String get cooldownWarning => isTr
      ? 'Çok hızlı paylaşım yapıyorsunuz, lütfen birkaç saniye bekleyin.'
      : 'You are posting too fast, please wait a few seconds.';
  String get verifyToVoteOrReport => isTr
      ? 'Bu işlem için @agu.edu.tr e-postanızla doğrulama yapmalısınız.'
      : 'Verify your @agu.edu.tr email to post, comment, or vote.';
  String operationFailed(String error) =>
      isTr ? 'İşlem başarısız: $error' : 'Operation failed: $error';

  // Feed Screen, Categories & Sorting
  String get addMessageTooltip => isTr ? 'Mesaj Ekle' : 'Add Message';
  String get settingsTooltip => isTr ? 'Ayarlar' : 'Settings';
  String get noMessagesTitle => isTr ? 'Henüz mesaj yok' : 'No messages yet';
  String get noMessagesSubtitle => isTr
      ? 'İlk öneriyi paylaşmak için sağ üstteki + butonuna dokun!'
      : 'Tap the + button at the top right to share the first post!';
  String get noCategoryMessages => isTr
      ? 'Bu kategoride henüz gönderi yok.'
      : 'No posts in this category yet.';
  String get addFirstMessage =>
      isTr ? 'İlk Mesajı Ekle' : 'Add First Message';
  String get retry => isTr ? 'Tekrar Dene' : 'Retry';
  String get messagePosted =>
      isTr ? 'Mesaj başarıyla paylaşıldı!' : 'Message posted successfully!';
  String get sortNewest => isTr ? 'En Yeni' : 'Newest';
  String get sortTop => isTr ? 'En Çok Desteklenen' : 'Top';

  String categoryLabel(String category) {
    if (isTr) return category;
    switch (category) {
      case ForumCategories.all:
        return 'All';
      case 'Yemekhane':
        return 'Cafeteria';
      case 'Ulaşım/Ring':
        return 'Transport/Shuttle';
      case 'Kütüphane':
        return 'Library';
      case 'Yurtlar':
        return 'Dorms';
      case 'Akademik':
        return 'Academic';
      case 'Sosyal/Kulüpler':
        return 'Social/Clubs';
      case ForumCategories.general:
        return 'General';
      default:
        return category;
    }
  }

  // SDG 16.7 Status Badges
  String statusLabel(String status) {
    if (isTr) return status;
    switch (status) {
      case PostStatuses.open:
        return 'Open';
      case PostStatuses.inReview:
        return 'In Review';
      case PostStatuses.resolved:
        return 'Resolved';
      default:
        return status;
    }
  }

  String get changeStatus => isTr ? 'Durumu Değiştir' : 'Change Status';
  String get selectStatusTitle =>
      isTr ? 'Gönderi Durumunu Seç' : 'Select Post Status';

  // Message Card
  String get upvoteTooltip => isTr ? 'Destekle (+1)' : 'Upvote (+1)';
  String get downvoteTooltip => isTr ? 'Eksi Oy (-1)' : 'Downvote (-1)';
  String get comment => isTr ? 'Yorum' : 'Comment';
  String get addComment => isTr ? 'Yorum ekle' : 'Add comment';

  // Create Post Sheet
  String get createPost => isTr ? 'Gönderi Oluştur' : 'Create Post';
  String get selectCategory => isTr ? 'Kategori Seç' : 'Select Category';
  String get titleLabel => isTr ? 'Başlık' : 'Title';
  String get titleHint => isTr
      ? 'Kampüsle ilgili bir öneri veya soru...'
      : 'A campus suggestion or question...';
  String get titleValidation =>
      isTr ? 'Lütfen bir başlık girin' : 'Please enter a title';
  String get contentLabel => isTr ? 'Mesaj / İçerik' : 'Message / Content';
  String get contentHint => isTr
      ? 'Düşüncelerini, önerilerini veya çözüm fikirlerini paylaş...'
      : 'Share your thoughts, suggestions, or solutions...';
  String get contentValidation =>
      isTr ? 'Lütfen mesajınızı yazın' : 'Please write your message';
  String get cancel => isTr ? 'İptal' : 'Cancel';
  String get postMessage => isTr ? 'Gönderiyi Paylaş' : 'Post Message';

  // Community Guidelines & Reporting
  String get guidelinesBanner => isTr
      ? 'Anonimlik özgürlüktür; hakaret ve kişisel hedef gösterme içerikleri topluluk kuralları gereği gizlenir.'
      : 'Anonymity is freedom; insults and personal targeting are hidden under community guidelines.';
  String get reportContent =>
      isTr ? 'Uygunsuz İçerik Bildir' : 'Report Content';
  String get reportedBadge => isTr ? 'Bildirildi' : 'Reported';
  String get reportSubmitted => isTr
      ? 'İçerik incelenmek üzere bildirildi.'
      : 'Content reported for review.';

  // Post Detail & Nested Comments
  String get postTitle => isTr ? 'Gönderi' : 'Post';
  String get postNotFound => isTr ? 'Gönderi bulunamadı.' : 'Post not found.';
  String commentsCount(int count) =>
      isTr ? 'Yorumlar ($count)' : 'Comments ($count)';
  String get noCommentsYet => isTr ? 'Henüz yorum yok' : 'No comments yet';
  String get beFirstToComment => isTr
      ? 'Düşüncelerini paylaşan ilk kişi ol!'
      : 'Be the first to share your thoughts!';
  String get like => isTr ? 'Beğen' : 'Like';
  String get reply => isTr ? 'Yanıtla' : 'Reply';
  String replyingTo(String author) =>
      isTr ? '$author kullanıcısına yanıt veriliyor' : 'Replying to $author';
  String get addCommentHint => isTr ? 'Yorum ekle...' : 'Add a comment...';
  String get writeReplyHint => isTr ? 'Yanıt yaz...' : 'Write a reply...';
  String get sendCommentTooltip => isTr ? 'Yorumu Gönder' : 'Send Comment';
  String get delete => isTr ? 'Sil' : 'Delete';
  String get onlyDeleteOwnComment => isTr
      ? 'Sadece kendi yorumlarını silebilirsin.'
      : 'You can only delete your own comments.';
  String get onlyDeleteOwnPost => isTr
      ? 'Sadece kendi gönderilerini silebilirsin.'
      : 'You can only delete your own posts.';
  String collapsedComments(int count) {
    if (isTr) {
      return '$count yorum daraltıldı';
    }
    return '$count ${count == 1 ? 'comment' : 'comments'} collapsed';
  }

  // Settings Screen & Demo Data
  String get appearance => isTr ? 'Görünüm' : 'Appearance';
  String get themeModeLabel => isTr ? 'Tema' : 'Theme';
  String get themeSystem => isTr ? 'Sistem' : 'System';
  String get themeLight => isTr ? 'Açık' : 'Light';
  String get themeDark => isTr ? 'Koyu' : 'Dark';
  String get languageLabel => isTr ? 'Dil' : 'Language';
  String get account => isTr ? 'Hesap' : 'Account';
  String get signedInAs => isTr ? 'Giriş yapılan hesap' : 'Signed in as';
  String get logOut => isTr ? 'Çıkış Yap' : 'Log Out';
  String get demoDataSection =>
      isTr ? 'Test & Demo Verileri' : 'Test & Demo Data';
  String get loadSampleAguData =>
      isTr ? 'Örnek AGÜ Verisi Yükle' : 'Load Sample AGÜ Data';
  String get loadSampleAguSubtitle => isTr
      ? 'Sunum ve test için örnek kampüs başlıklarını yükler'
      : 'Loads sample campus posts for testing & presentation';
  String get resetAllData =>
      isTr ? 'Tüm Verileri Sıfırla' : 'Reset All Data';
  String get resetAllDataSubtitle => isTr
      ? 'Yerel depolamadaki tüm gönderi ve yorumları temizler'
      : 'Clears all locally stored posts and comments';
  String get sampleDataLoaded =>
      isTr ? 'Örnek AGÜ verileri yüklendi!' : 'Sample AGÜ data loaded!';
  String get allDataCleared =>
      isTr ? 'Tüm yerel veriler sıfırlandı.' : 'All local data cleared.';
}
