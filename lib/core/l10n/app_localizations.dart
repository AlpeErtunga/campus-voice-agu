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
  String get profile => isTr ? 'Profil' : 'Profile';
  String get save => isTr ? 'Kaydet' : 'Save';

  // Login / Sign Up Screen
  String get loginWelcome => 'Campus Voice';
  String get loginSubtitle => isTr
      ? 'AGÜ kampüs öneri ve tartışmalarına katıl.'
      : 'Join AGÜ campus suggestions and discussions.';
  String get signInTab => isTr ? 'Giriş Yap' : 'Sign In';
  String get signUpTab => isTr ? 'Kayıt Ol' : 'Sign Up';
  String get nicknameLabel => isTr ? 'Kullanıcı Adı' : 'Username';
  String get nicknameHint =>
      isTr ? 'örn. u/ogrenci (boş bırakılabilir)' : 'e.g. u/student (optional)';
  String get aguEmailLabel =>
      isTr ? 'AGÜ E-posta Adresi' : 'AGÜ Email Address';
  String get aguEmailHint => 'ad.soyad@agu.edu.tr';
  String get emailOrUsernameLabel =>
      isTr ? 'E-posta veya Kullanıcı Adı' : 'Email or Username';
  String get emailOrUsernameHint =>
      isTr ? 'ad.soyad@agu.edu.tr veya u/ogrenci' : 'name@agu.edu.tr or u/student';
  String get invalidEmailOrUsername => isTr
      ? 'Lütfen e-posta adresinizi veya kullanıcı adınızı girin.'
      : 'Please enter your email or username.';
  String get passwordLabel => isTr ? 'Şifre' : 'Password';
  String get passwordHint => isTr ? 'En az 6 karakter' : 'At least 6 characters';
  String get invalidAguEmail => isTr
      ? 'Lütfen geçerli bir @agu.edu.tr veya @ogr.agu.edu.tr e-posta adresi girin.'
      : 'Please enter a valid @agu.edu.tr or @ogr.agu.edu.tr email address.';
  String get invalidPassword => isTr
      ? 'Şifre en az 6 karakter olmalıdır.'
      : 'Password must be at least 6 characters.';
  String get signUpConfirmationSent => isTr
      ? 'Kayıt başarılı! E-postana gelen doğrulama bağlantısına tıklayıp giriş yapabilirsin.'
      : 'Account created! Click the confirmation link sent to your email, then sign in.';
  String get forgotPassword => isTr ? 'Şifremi Unuttum?' : 'Forgot Password?';
  String get resetPasswordTitle => isTr ? 'Şifre Sıfırla' : 'Reset Password';
  String get resetPasswordDescription => isTr
      ? 'AGÜ e-posta adresini veya kullanıcı adını gir; kayıtlı e-postana şifre sıfırlama bağlantısı göndereceğiz.'
      : 'Enter your AGÜ email or username; we will send a password reset link to your email.';
  String get sendResetLink =>
      isTr ? 'Sıfırlama Bağlantısı Gönder' : 'Send Reset Link';
  String get resetPasswordSent => isTr
      ? 'Şifre sıfırlama bağlantısı e-posta adresine gönderildi.'
      : 'Password reset link sent to your email.';
  String get notSignedIn => isTr ? 'Misafir (Salt Okunur)' : 'Guest (Read-Only)';
  String get signInToParticipate => isTr
      ? 'Paylaşım, yorum ve oylama için AGÜ hesabınla giriş yap.'
      : 'Sign in with your AGÜ account to post, comment, or vote.';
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
      ? 'Bu işlem için @agu.edu.tr hesabınızla giriş yapmalısınız.'
      : 'Sign in with your @agu.edu.tr email to post, comment, or vote.';
  String operationFailed(String error) =>
      isTr ? 'İşlem başarısız: $error' : 'Operation failed: $error';

  // Feed Screen, Search, Pagination, Categories & Sorting
  String get addMessageTooltip => isTr ? 'Mesaj Ekle' : 'Add Message';
  String get settingsTooltip => isTr ? 'Ayarlar' : 'Settings';
  String get searchHint => isTr
      ? 'Başlık, içerik veya yazar ara...'
      : 'Search posts, content, or authors...';
  String get noSearchResults => isTr
      ? 'Aramanızla eşleşen gönderi bulunamadı.'
      : 'No posts match your search.';
  String get loadMore => isTr ? 'Daha Fazla Yükle' : 'Load More';
  String showingCount(int shown, int total) => isTr
      ? '$shown / $total gönderi gösteriliyor'
      : 'Showing $shown of $total posts';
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

  // SDG 16.7 Status Badges & Official Note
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
  String get statusNoteLabel => isTr
      ? 'Resmi Durum Notu (İsteğe Bağlı)'
      : 'Official Status Note (Optional)';
  String get statusNoteHint => isTr
      ? 'Örn: Öğrenci Dekanlığına iletildi, bu hafta incelenecek.'
      : 'e.g. Forwarded to Student Affairs for review this week.';
  String get officialNoteTitle => isTr ? 'Yönetim Notu' : 'Official Note';

  // Message Card, Bookmarks & Share
  String get upvoteTooltip => isTr ? 'Destekle (+1)' : 'Upvote (+1)';
  String get downvoteTooltip => isTr ? 'Eksi Oy (-1)' : 'Downvote (-1)';
  String get comment => isTr ? 'Yorum' : 'Comment';
  String get addComment => isTr ? 'Yorum ekle' : 'Add comment';
  String get bookmarkTooltip => isTr ? 'Kaydet' : 'Save';
  String get removeBookmarkTooltip =>
      isTr ? 'Kaydedilenlerden Çıkar' : 'Remove from saved';
  String get savedPostMessage => isTr ? 'Gönderi kaydedildi.' : 'Post saved.';
  String get removedSavedPostMessage =>
      isTr ? 'Kaydedilenlerden çıkarıldı.' : 'Removed from saved.';
  String get shareTooltip => isTr ? 'Paylaş' : 'Share';
  String get shareCopiedMessage => isTr
      ? 'Gönderi bağlantısı panoya kopyalandı.'
      : 'Post link copied to clipboard.';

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
  String get addPhoto => isTr ? 'Fotoğraf Ekle' : 'Add Photo';
  String get addDocument => isTr ? 'Belge Ekle' : 'Add Document';
  String get removeAttachmentTooltip =>
      isTr ? 'Eki Kaldır' : 'Remove Attachment';
  String get openDocument =>
      isTr ? 'Belgeyi Aç / İndir' : 'Open / Download Document';
  String get fileTooLarge => isTr
      ? 'Dosya boyutu en fazla 10 MB olabilir.'
      : 'File size must be 10 MB or smaller.';

  // Community Guidelines & Reporting
  String get guidelinesBanner => isTr
      ? 'Anonimlik özgürlüktür; hakaret ve kişisel hedef gösterme içerikleri topluluk kuralları gereği gizlenir.'
      : 'Anonymity is freedom; insults and personal targeting are hidden under community guidelines.';
  String get reportContent =>
      isTr ? 'Uygunsuz İçerik Bildir' : 'Report Content';
  String get reportDialogTitle =>
      isTr ? 'Uygunsuz İçerik Bildir' : 'Report Content';
  String get reportReasonLabel => isTr ? 'Bildirim Nedeni' : 'Reason';
  List<String> get reportReasons => isTr
      ? const [
          'Hakaret / Nefret Söylemi',
          'Kişisel Veri Paylaşımı',
          'Spam / Reklam',
          'Yanlış Kategori',
          'Diğer',
        ]
      : const [
          'Harassment / Hate Speech',
          'Personal Data Sharing',
          'Spam / Advertising',
          'Wrong Category',
          'Other',
        ];
  String get reportDetailsLabel => isTr
      ? 'Detaylı Açıklama (İsteğe Bağlı)'
      : 'Detailed Explanation (Optional)';
  String get reportDetailsHint => isTr
      ? 'Moderasyon ekibine yardımcı olacak detayları yazabilirsin...'
      : 'Add details that help moderators review this content...';
  String get submitReport => isTr ? 'Bildir' : 'Submit Report';
  String get reportedBadge => isTr ? 'Bildirildi' : 'Reported';
  String get reportSubmitted => isTr
      ? 'İçerik incelenmek üzere bildirildi.'
      : 'Content reported for review.';

  // Delete Confirmation & 3s Undo
  String get confirmDeleteTitle =>
      isTr ? 'Silmeyi Onayla' : 'Confirm Deletion';
  String get confirmDeletePostBody => isTr
      ? 'Bu gönderi ve altındaki tüm yorumlar silinecek. Devam etmek istiyor musun?'
      : 'This post and all its comments will be deleted. Do you want to continue?';
  String get confirmDeleteCommentBody => isTr
      ? 'Bu yorum ve alt yanıtları silinecek. Devam etmek istiyor musun?'
      : 'This comment and its replies will be deleted. Do you want to continue?';
  String get postDeletedUndo => isTr ? 'Gönderi silindi.' : 'Post deleted.';
  String get commentDeletedUndo => isTr ? 'Yorum silindi.' : 'Comment deleted.';
  String get undo => isTr ? 'Geri Al' : 'Undo';
  String get restoredMessage =>
      isTr ? 'Silme işlemi geri alındı.' : 'Deletion undone.';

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

  // Profile Screen
  String get editNickname =>
      isTr ? 'Kullanıcı Adını Düzenle' : 'Edit Username';
  String get nicknameUpdated =>
      isTr ? 'Kullanıcı adı güncellendi.' : 'Username updated.';
  String get invalidNickname => isTr
      ? 'Kullanıcı adı en az 2 karakter olmalıdır.'
      : 'Username must be at least 2 characters.';
  String get totalKarma => isTr ? 'Toplam Destek' : 'Total Karma';
  String get myPostsTab => isTr ? 'Gönderilerim' : 'My Posts';
  String get myCommentsTab => isTr ? 'Yorumlarım' : 'My Comments';
  String get savedTab => isTr ? 'Kaydedilenler' : 'Saved';
  String get noUserPosts =>
      isTr ? 'Henüz gönderi paylaşmadın.' : 'You have not posted yet.';
  String get noUserComments =>
      isTr ? 'Henüz yorum yapmadın.' : 'You have not commented yet.';
  String get noSavedPosts => isTr
      ? 'Henüz kaydettiğin bir gönderi yok.'
      : 'You have no saved posts yet.';

  // Admin Moderation Screen
  String get moderationPanel =>
      isTr ? 'Moderasyon Paneli' : 'Moderation Panel';
  String get moderationSubtitle => isTr
      ? 'Raporlanan içerikleri incele ve kullanıcıları yönet'
      : 'Review reported content and manage users';
  String get reportsTab => isTr ? 'Raporlar' : 'Reports';
  String get usersTab => isTr ? 'Kullanıcılar' : 'Users';
  String get noReports =>
      isTr ? 'İncelenecek rapor bulunmuyor.' : 'No reports to review.';
  String get noUsers =>
      isTr ? 'Kayıtlı kullanıcı bulunamadı.' : 'No users found.';
  String reportedBy(String name) =>
      isTr ? 'Bildiren: $name' : 'Reported by: $name';
  String get targetTypePost => isTr ? 'Gönderi' : 'Post';
  String get targetTypeComment => isTr ? 'Yorum' : 'Comment';
  String get deletedContentFallback =>
      isTr ? '[İçerik silinmiş]' : '[Content already deleted]';
  String get dismissReport => isTr ? 'Raporu Kapat' : 'Dismiss';
  String get deleteContent => isTr ? 'İçeriği Sil' : 'Delete Content';
  String get banUser => isTr ? 'Engelle' : 'Ban';
  String get unbanUser => isTr ? 'Engeli Kaldır' : 'Unban';
  String get bannedBadge => isTr ? 'ENGELLİ' : 'BANNED';
  String get reportDismissed => isTr ? 'Rapor kapatıldı.' : 'Report dismissed.';
  String get userBannedSuccess =>
      isTr ? 'Kullanıcı engellendi.' : 'User banned.';
  String get userUnbannedSuccess =>
      isTr ? 'Kullanıcının engeli kaldırıldı.' : 'User unbanned.';

  // Settings Screen & Demo Data
  String get appearance => isTr ? 'Görünüm' : 'Appearance';
  String get themeModeLabel => isTr ? 'Tema' : 'Theme';
  String get themeSystem => isTr ? 'Sistem' : 'System';
  String get themeLight => isTr ? 'Açık' : 'Light';
  String get themeDark => isTr ? 'Koyu' : 'Dark';
  String get languageLabel => isTr ? 'Dil' : 'Language';
  String get account => isTr ? 'Hesap' : 'Account';
  String get profileCustomizations =>
      isTr ? 'Profil Özelleştirme ve Güvenlik' : 'Profile & Security';
  String get viewProfileSubtitle => isTr
      ? 'Gönderilerin, yorumların ve kaydettiklerin'
      : 'Your posts, comments, and saved items';
  String get changeUsername =>
      isTr ? 'Kullanıcı Adını Değiştir' : 'Change Username';
  String get changeUsernameSubtitle => isTr
      ? 'Gönderi ve yorumlarda görünen takma adını güncelle'
      : 'Update the nickname shown on your posts and comments';
  String get avatarColor => isTr ? 'Avatar Rengi' : 'Avatar Color';
  String get avatarColorSubtitle => isTr
      ? 'Profil simgenin rengini seç'
      : 'Choose the color of your profile avatar';
  String get selectAvatarColor =>
      isTr ? 'Avatar Rengi Seç' : 'Choose Avatar Color';
  String get avatarColorUpdated =>
      isTr ? 'Avatar rengi güncellendi.' : 'Avatar color updated.';
  String get changePassword => isTr ? 'Şifremi Değiştir' : 'Change Password';
  String get changePasswordSubtitle => isTr
      ? 'Hesabın için yeni bir şifre belirle'
      : 'Set a new password for your account';
  String get newPasswordLabel => isTr ? 'Yeni Şifre' : 'New Password';
  String get confirmPasswordLabel =>
      isTr ? 'Yeni Şifre (Tekrar)' : 'Confirm New Password';
  String get passwordsDoNotMatch =>
      isTr ? 'Şifreler eşleşmiyor.' : 'Passwords do not match.';
  String get passwordUpdated =>
      isTr ? 'Şifreniz başarıyla güncellendi.' : 'Password updated successfully.';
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
