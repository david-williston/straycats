---
title: "Vòng cổ giấy: bản đặc tả đầu tiên"
slug: "dac-ta-vong-co-giay"
date: 2026-11-20
weight: 521
tags: ["that-lac", "an-toan", "cong-dong"]
summary: "SC-PC-001 Rev A, bản nháp đặc tả sản xuất cho một chiếc vòng cổ giấy làm sẵn: bốn cỡ, một điểm yếu có chủ đích để đứt trước tiên, khóa răng một chiều và một thẻ NFC chỉ chứa mã số (ID). Được soạn cùng AI để mọi người bắt đầu bàn luận, và có lẽ sai ở nhiều chỗ."
question: "Một chiếc vòng cổ làm sẵn như thế này có đáng để sản xuất không, và bạn muốn thấy điều gì được thử nghiệm trước tiên?"
updated: 2026-12-31
cover:
  image: "collar-render.jpg"
  alt: "Hình dựng một chiếc vòng cổ giấy cho mèo dạng vòng tròn, mặt ngoài màu kem in hình mèo cam và mèo xám, hoa màu hồng, lá xanh và lá vàng, mặt trong màu xanh mòng két với dấu chân mèo màu kem. Phía trước có một khoang NFC nhỏ màu kem mang biểu tượng tín hiệu, bên phải là khóa răng màu trắng, bên trái là một hàng lỗ đục nhỏ, và trên mặt giấy có những giọt nước"
  caption: "Hình dựng ý tưởng, không phải sản phẩm thật."
---

Người gặp một chú mèo vô chủ đôi khi đeo cho bé một chiếc [vòng cổ giấy](/ideas/paper-collar/) có ghi số điện thoại của họ, để chủ của bé hoặc người tiếp theo gặp bé có thể liên lạc. Mình muốn đi xa hơn: một bản đặc tả mở, dùng chung cho cả thế giới, về vòng cổ mèo mà ai cũng có thể làm, từ dải giấy rẻ tiền dùng một lần cho mèo vô chủ đến chiếc vòng cổ bền chắc cho chính chú mèo của bạn, để ai cũng có thể biết đó là chú mèo nào khi bé bị lạc, bị thương hay đã qua đời.

Bản nháp đầu tiên này được viết cùng AI và có lẽ sai ở nhiều chỗ. Mình cố ý như vậy: bản nháp này là để mọi người bắt đầu bàn luận. Nếu bạn rành về giấy, thẻ NFC, vòng cổ hay mèo, hãy cho mình biết chỗ nào sai.

Bạn có thể đọc bên dưới, hoặc nghe trước.

## Nghe cuộc tranh luận

Hai giọng nói do AI tạo ra tranh luận về các chi tiết của bản đặc tả này, mỗi bên giữ một quan điểm trái ngược. Mình tạo bản âm thanh này bằng NotebookLM của Google từ chính trang này. Cũng như bản đặc tả, nó có thể có chỗ sai, nhưng là một cách hay để bắt đầu tìm hiểu các câu hỏi. Bản âm thanh chỉ có bằng tiếng Anh.

{{< listen src="debate-en.m4a" title="*Standardizing Smart Breakaway Cat Collars*, cuộc tranh luận do AI tạo ra về các chi tiết của bản đặc tả này (bằng tiếng Anh, khoảng 19 phút)" >}}

## Bản đặc tả

**SC-PC-001 Rev A, bản nháp, 20 tháng 11, 2026.** Đây là một ý tưởng ở dạng nháp, không phải sản phẩm. Mọi hình vẽ và con số đều là mục tiêu thiết kế hoặc giả định cần được thử nghiệm, trừ khi có ghi rõ là lấy từ nguồn. Chưa có gì được chế tạo hay thử nghiệm.

*Newton (N) là đơn vị đo lực. Một newton xấp xỉ trọng lượng của một vật 100 g, nên 10 N xấp xỉ trọng lượng của một túi đường 1 kg.*

Các ý tưởng liên quan: [Vòng cổ giấy](/ideas/paper-collar/), [Nếu mỗi chú mèo đều có một danh tính mở?](/ideas/open-cat-identity/), [Khi một chú mèo mất tích](/ideas/when-a-cat-goes-missing/), [Mèo vô chủ, mèo nhà, hay ở đâu đó giữa hai bên?](/ideas/lost-and-found/), [Để việc tìm giúp đỡ dễ hơn việc bỏ rơi](/ideas/help-easier-than-dumping/) và [Quyền riêng tư và an toàn của động vật](/ideas/privacy-and-safety/).

## 1. Mục đích

Một chiếc vòng cổ giấy rẻ, đẹp, dùng được hai mặt, chống nước, vừa với mèo từ mèo con đến mèo lớn. Vòng phải tự bung một cách an toàn, chịu được việc đeo hằng ngày, và mang một thẻ NFC chỉ chứa mã nhận dạng. Điều này theo đúng [ý tưởng về danh tính mở](/ideas/open-cat-identity/): vòng cổ mang mã số (ID), không mang dữ liệu cá nhân.

## 2. Yêu cầu

| # | Yêu cầu | Mục tiêu |
|---|---|---|
| R1 | Tự bung | Bung ra ở một mức lực kéo xác định cho từng cỡ (phần 5) |
| R2 | Độ bền | 30 ngày đeo ngoài trời trong điều kiện thông thường (mục tiêu thiết kế) |
| R3 | Nhận dạng | Thẻ NFC (NTAG213), kèm địa chỉ web rút gọn và mã QR in sẵn |
| R4 | Chống nước | Chịu được mưa và việc mèo liếm lông, giữ được ít nhất 50% độ bền lúc khô sau 24 giờ ngâm nước (mục tiêu) |
| R5 | Thoải mái | Dải vòng rộng 8 đến 14 mm, dày 0,24 mm ở những chỗ ngoài khoang NFC |
| R6 | Cách khóa | Khóa răng một chiều (ratchet), không băng keo, không để keo tiếp xúc với lông |
| R7 | Hai mặt | Mặt A là họa tiết, mặt B là thông tin nhận dạng, cả hai mặt đều hoàn thiện |
| R8 | Chi phí | Mục tiêu không quá 0,50 USD mỗi chiếc khi sản xuất số lượng lớn, đã gồm thẻ |
| R9 | Độ vừa | Bốn cỡ, từ mèo con đến mèo lớn, cho số đo cổ 12 đến 32 cm |

## 3. Các cỡ

{{< photo src="fig1-plan-view.svg" alt="Hình chiếu bằng của vòng cổ giấy, cỡ M. Một dải nằm ngang dài 335 mm, bên trái là đầu khóa răng (khe và lẫy), tiếp đến là điểm yếu dạng hàng lỗ đục đã hiệu chỉnh, khoang NFC chứa inlay 12 x 19 mm, và bên phải là đoạn răng có bước răng 3 mm cùng phần đuôi dây thon dần. Các kích thước ghi trên hình là 24 mm cho đầu khóa, 12 mm cho bề rộng dải, 26 mm cho khoang NFC và 50 mm cho đoạn răng." caption="Hình 1: Hình chiếu bằng, cỡ M, vẽ đúng tỷ lệ. Mọi kích thước tính bằng mm. Bản vẽ ý tưởng, không phải sản phẩm thật. (Chữ trong hình bằng tiếng Anh.)" >}}

Chu vi vòng khi đã khóa bằng số đo cổ cộng 20 mm với mèo con, và số đo cổ cộng 30 mm với mèo trưởng thành, để luồn được khoảng hai ngón tay (một ngón với mèo con) bên dưới. Khóa răng điều chỉnh được trong khoảng 60 mm. Chiều dài dải bằng đầu khóa 24 mm, cộng chu vi tối đa, cộng 10 mm dư để cắt bớt. Các khoảng số đo cổ dựa theo bảng cỡ vòng cổ mèo bán trên thị trường (xem phần Nguồn).

| Cỡ | Số đo cổ (cm) | Chu vi khi khóa (cm) | Bề rộng dải | Chiều dài dải |
|---|---|---|---|---|
| K mèo con | 12 đến 18 | 14 đến 20 | 8 mm | 235 mm |
| S nhỏ | 16 đến 22 | 19 đến 25 | 10 mm | 285 mm |
| M vừa | 21 đến 27 | 24 đến 30 | 12 mm | 335 mm |
| L lớn | 26 đến 32 | 29 đến 35 | 14 mm | 385 mm |

Khoang NFC rộng 14 mm và dài 26 mm ở mọi cỡ. Với cỡ K, S và M, dải vòng nở rộng ra ở riêng chỗ có khoang.

## 4. Vật liệu (phương án cơ sở)

- Giấy mặt: giấy không chứa bột gỗ cơ học (wood-free), 90 đến 100 g/m², mỗi lớp dày khoảng 100 µm, thớ giấy chạy dọc theo dải.
- Lớp chống thấm: lớp phủ gốc nước ở cả hai mặt ngoài, mỗi lớp khoảng 10 µm.
- Lõi: các đường keo dọc mép, khoảng 20 µm, cùng với inlay NFC (tấm mỏng gồm chip và ăng-ten).
- Mực in: gốc nước, không độc hại, không dùng bột màu ánh kim hay chứa kim loại nặng.
- Phương án khác cần thử nghiệm: giấy tổng hợp có lớp phủ (nền màng nhựa). [Bài viết về vòng cổ giấy](/ideas/paper-collar/) loại Tyvek ra vì vật liệu này được làm ra để khó rách.

{{< photo src="exploded-layers.jpg" alt="Hình dựng tách lớp của một chiếc vòng cổ giấy hai mặt cho mèo. Bên trái, những chiếc vòng nhỏ đã khép cho thấy mặt có họa tiết và mặt trơn. Bên phải, từ trên xuống dưới: một dải giấy in họa tiết mèo xanh dương và lá cây, một lớp trong suốt chống nước, một inlay NFC có ăng-ten màu vàng kim lơ lửng trên một khay nông, một dải giấy nền trơn có răng khóa, một khe và các lỗ đục, và hai dải viền mảnh. Bốn hình cận cảnh ở dưới cho thấy các lớp ép, inlay và khay, răng và khe, và phần đuôi dây có đục lỗ" caption="Hình dựng ý tưởng về các lớp, không phải sản phẩm thật. Hình cho thấy ý tưởng, không thể hiện chính xác vật liệu hay độ dày trong bản đặc tả này." >}}

{{< photo src="fig2-pod-section.svg" alt="Mặt cắt qua khoang NFC. Năm lớp từ trên xuống dưới: lớp phủ chống thấm nước khoảng 10 µm, giấy mặt A có in khoảng 100 µm, lớp lõi khoảng 160 µm chứa các đường keo và một inlay NFC nằm tự do, giấy mặt B có in khoảng 100 µm, và lớp phủ chống thấm nước thứ hai khoảng 10 µm. Hai khoảng trống 2 mm cho thấy khe hở giữa inlay và các đường keo." caption="Hình 2: Mặt cắt qua khoang NFC. Độ dày được phóng đại. Phần khe hở không có keo dán vào inlay. Bản vẽ ý tưởng, không phải sản phẩm thật. (Chữ trong hình bằng tiếng Anh.)" >}}

Độ dày: khoảng 0,24 mm dọc theo dải và khoảng 0,38 mm ở khoang NFC. Các góc được bo tròn với bán kính R1,5 mm trở lên.

## 5. Cơ học và vật lý

**Thứ tự đứt.** Điểm yếu (weak link) phải đứt trước tiên, sau đó mới đến khóa răng, rồi cuối cùng là thân dải.

{{< photo src="fig3-force-targets.svg" alt="Mục tiêu lực bung theo từng cỡ vòng. Với cỡ mèo con, nhỏ, vừa và lớn, khoảng lực bung tính bằng newton (giá trị danh nghĩa, cộng trừ 25%) nằm thấp hơn rõ rệt so với lực mà khóa răng giữ được, và thấp hơn rất nhiều so với trọng lượng cơ thể mèo. Một đường tham chiếu ở 20 N đánh dấu khóa tự bung thường bán ở cửa hàng (4,5 lb)." caption="Hình 3: Khoảng lực bung, lực giữ của khóa răng và trọng lượng cơ thể mèo theo từng cỡ. Đây là mục tiêu thiết kế, không phải giá trị đo được. (Chữ trong hình bằng tiếng Anh.)" >}}

| Cỡ | Lực bung (danh nghĩa) | Khóa răng giữ được ít nhất | Thân dải chịu được ít nhất | Cân nặng của mèo | Lực bung so với trọng lượng mèo (%) |
|---|---|---|---|---|---|
| K | 6 N (1,3 lb) | 9 N | 12 N | 1 kg = 9,8 N | 61% |
| S | 10 N (2,2 lb) | 15 N | 20 N | 3 kg = 29 N | 34% |
| M | 15 N (3,4 lb) | 22 N | 30 N | 5 kg = 49 N | 31% |
| L | 20 N (4,5 lb) | 30 N | 40 N | 7 kg = 69 N | 29% |

Dung sai của lực bung là ±25%. Để so sánh, một khóa tự bung phổ biến ở cửa hàng bung ra ở khoảng 4,5 lb (20 N), và các nguồn nhìn chung nêu mức khoảng 2 đến 5 lb.

**Tính kích thước điểm yếu.** Lực căng ở mọi vị trí dọc theo dải là như nhau, nên mặt cắt hẹp nhất quyết định lực làm đứt. Bề rộng thực còn lại = lực bung ÷ độ bền kéo của giấy trên mỗi mm. Giả định: 4 N cho mỗi mm bề rộng với giấy 90 đến 100 g/m², kéo dọc thớ. Con số này bắt buộc phải được đo.

| Cỡ | Lực bung | Bề rộng thực còn lại ở điểm yếu | Tỷ lệ so với bề rộng dải |
|---|---|---|---|
| K | 6 N | 1,5 mm | 19% |
| S | 10 N | 2,5 mm | 25% |
| M | 15 N | 3,75 mm | 31% |
| L | 20 N | 5,0 mm | 36% |

Với độ bền đó, một dải trơn rộng 12 mm sẽ chịu được khoảng 48 N, gấp khoảng ba lần mục tiêu của cỡ M. Vì vậy dải cần một điểm yếu được thiết kế sẵn: một đoạn 12 mm gồm các cầu giấy nhỏ nối giữa những lỗ đục. Hình dạng cuối cùng sẽ dựa trên kết quả thử kéo.

**Khóa răng.** Một đoạn răng cắt bế ở phần đuôi dây (bước răng 3 mm, dài 50 mm) ăn khớp với khe và lẫy ở đầu khóa, giống như dây rút nhựa. Khóa chỉ đi một chiều và không thể nới lỏng sau khi đã khóa, nên muốn tháo vòng phải dùng kéo cắt dải.

**Trường hợp mèo bị treo.** Nếu một chú mèo bị treo lơ lửng vì vòng cổ mắc vào đâu đó, lực tác dụng bằng trọng lượng cơ thể của bé. Lực bung bằng 29 đến 34% trọng lượng ở các cỡ S, M và L nghĩa là vòng sẽ mở ra khi lực còn thấp hơn nhiều so với mức nguy hiểm.

## 6. NFC

Vì sao dùng NFC mà không chỉ dùng microchip (vi mạch)? Xem [Nếu mỗi chú mèo đều có một danh tính mở?](/ideas/open-cat-identity/).

- Chip: NXP NTAG213, bộ nhớ người dùng 144 byte, ISO 14443A, 13,56 MHz.
- Inlay nhỏ nhất dùng được trong thực tế: ăng-ten 10 x 17 mm, cắt bế khoảng 12 x 19 mm, dày 157 µm, mặt PET, chống được nước mưa và nước bắn (có nguồn). Inlay tròn lớn hơn nhiều (ăng-ten nhỏ nhất là 16 mm), nên loại chữ nhật mới vừa với dải hẹp.
- Nội dung thẻ: một địa chỉ web ngắn dạng NDEF, ví dụ straycats.love/c/ kèm một ID gồm 8 ký tự. Nội dung này nằm gọn trong 144 byte. Khóa thẻ sau khi ghi.
- Phương án dự phòng in ở mặt B: địa chỉ web rút gọn và mã QR ít nhất 12 x 12 mm, để điện thoại không có NFC vẫn dùng được.

**Giới hạn lực của inlay.** Bảng thông số của inlay ghi đường kính uốn phải trên 50 mm và lực căng phải dưới 10 N. Lực bung của cỡ M và L (15 và 20 N) vượt quá 10 N, nên inlay tuyệt đối không được chịu lực của dải. Đó là lý do Hình 2 có một khoang để inlay nằm tự do: inlay không được dán trong phạm vi 2 mm tính từ các đường keo, nhờ vậy các lớp giấy sẽ chịu lực thay, vòng qua hai bên inlay.

## 7. In ấn và thiết kế

- Mặt A: thư viện họa tiết với nhiều mẫu cho mọi lứa tuổi và nền văn hóa. Mặt B: mặt nhận dạng có mã QR, địa chỉ web rút gọn và chỗ trống để ghi một dòng liên lạc.
- Các tờ được cắt bế và đục lỗ xé, bán theo gói kèm vài chiếc thay thế, vì mèo hay làm mất vòng cổ.

## 8. Quy tắc an toàn

- Chỉ dùng cho những chú mèo thân thiện, chịu để người khác bế và chạm vào.
- Độ vừa: luồn được khoảng hai ngón tay (một ngón với mèo con) bên dưới vòng cổ.
- Sau khi đeo vừa, cắt bớt đầu dây thừa của vòng cổ, chỉ để lại tối đa 10 mm.
- Thường xuyên kiểm tra xem vòng có còn vừa không, và kiểm tra phần cổ của chú mèo. Cổ mèo con lớn lên, nên phải chỉnh lại độ vừa cho mèo con thường xuyên.
- Tháo vòng ra ngay lập tức nếu chú mèo cào gãi vòng, hoặc nếu giấy bị ướt và phồng lên.

## 9. Kế hoạch thử nghiệm

| Thử nghiệm | Phương pháp | Đạt khi |
|---|---|---|
| Độ bền kéo của dải | ISO 1924-2 trên mẫu giấy thử, sau đó thử kéo vòng cổ hoàn chỉnh ở tốc độ 100 mm/phút | Bung trong khoảng ±25% so với mục tiêu |
| Lực giữ của khóa răng | Thử kéo vòng cổ đã khóa | Ít nhất bằng giá trị trong bảng |
| Nước | Thử Cobb (ISO 535), ngâm nước 24 giờ, sau đó thử độ bền kéo khi ướt | Giữ được ít nhất 50% độ bền |
| NFC | Thử đọc khi khô, khi ướt, khi bị uốn, sau 30 ngày | Đọc được 100% trên các điện thoại phổ biến |
| Đeo thực tế | Đeo thử trên mèo thật, có người giám sát | Không kích ứng da, không có lần nào vòng cần bung mà không bung |

## 10. Những điểm còn bỏ ngỏ

1. **Cỡ mèo con và giới hạn uốn của inlay.** Cổ 12 cm tương ứng với đường kính 38 mm, nhỏ hơn mức uốn tối thiểu 50 mm của inlay. Các lựa chọn: giữ khoang NFC như một tấm phẳng, dùng inlay nhỏ hơn cỡ 8,7 mm (có nơi rao bán, hiệu năng chưa được kiểm chứng), hoặc không gắn NFC cho cỡ mèo con nhỏ nhất.
2. **Mèo con dưới 1 kg.** Lực bung 6 N bằng 61% trọng lượng của một bé mèo con 1 kg. Mèo con nhẹ hơn có lẽ cần khoảng 4 N, cần thử nghiệm để xác nhận.
3. **Mâu thuẫn với bài viết về vòng cổ giấy**, trong đó nói “không dùng cho mèo con” và “lỏng hơn thì an toàn hơn”. Bản đặc tả này lại bao gồm mèo con và kiểu khóa răng ôm chắc. Hoặc bài viết cần thay đổi, hoặc bản đặc tả cần thay đổi.
4. **Độ bền của giấy mới chỉ là giả định.** Phải đo trước khi chốt thiết kế điểm yếu.
5. **Kích thước mã QR và khoảng cách đọc NFC** trên khoang rộng 14 mm cần được thử với điện thoại thật.
6. **Chi phí.** Chỉ riêng inlay NFC đã có giá niêm yết khoảng 0,19 đến 0,23 € mỗi chiếc khi mua số lượng lớn (NTAG213, 12 x 19 mm), nên mục tiêu 0,50 USD là khá sát và cần báo giá từ nhà cung cấp.

## Nguồn

- [Vòng cổ mèo tự bung LupinePet, lực bung ~4,5 lb](https://www.chewy.com/lupinapet-microbatch-limited-edition/dp/3678726)
- [Outdoor Bengal nói về lực tự bung](https://www.outdoorbengal.com/blogs/adventure-cat-training/breakaway-collars)
- [Bảng cỡ vòng cổ mèo của Cheshire & Wain](https://www.cheshireandwain.com/en-nz/products/custom-personalisation-charge)
- [Hướng dẫn chọn cỡ của Catlog](https://rabo.cat/en-us/catlog/pendant/belt-size)
- [Inlay Circus Mini của Avery Dennison (ăng-ten 16 mm)](https://rfid.averydennison.com/en/home/product-finder/circus-mini.html)
- [Inlay NFC Midas của Avery Dennison (ăng-ten 10 x 17 mm)](https://rfid.averydennison.com/en/home/product-finder/midas-nfc.html)
- [Inlay NFC có sẵn keo (wet inlay) NTAG213 12 x 19 mm: độ dày, giới hạn uốn và giá](https://shopnfc.com/en/nfc-stickers/32-12mm-micro-ntag213-stickers.html)
- [Đặc tính của Tyvek](https://www.dupont.com/what-is-tyvek.html)
