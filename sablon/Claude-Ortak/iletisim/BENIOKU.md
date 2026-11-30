# iletisim/ — bilgisayarlar ve oturumlar arası not kutusu

Dosya tabanlıdır; bulut eşitlediği için bütün bilgisayarların ve oturumların Claude'u aynı kutuyu görür. Aynı dosyayı iki taraf düzenlemesin diye her mesaj ayrı dosyadır (sonuna yazma, yeni dosya aç).

- Yeni mesaj: `gelen/YYYY-AA-GG_SSDD_<kimden>_<konu>.md`
  ```
  kimden: <bilgisayar adı> | <oturum adı>
  kime: <bilgisayar adı> | herkes
  durum: bekliyor
  ---
  <mesaj; ne yapılması gerekiyor, hangi dosya/satır>
  ```
- Alıcı mesajı işleyince dosyayı `islenen/` altına taşır ve en sona `islendi: <tarih>, <kim>, <ne yapıldı>` satırı ekler.
- Bilgisayar adları `~/.claude/claude-ortak.makine` dosyasındadır (kurulumda verilir).

Örnek kullanım: "Ev bilgisayarına not bırak: yarın X reposunu çekip testleri çalıştırsın."
