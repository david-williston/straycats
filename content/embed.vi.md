---
title: "Thêm thẻ StrayCats vào trang web của bạn"
slug: "nhung-the"
summary: "Một tấm thẻ nhỏ, miễn phí, liên kết trang web của bạn với dự án StrayCats. Chỉ cần dán hai dòng HTML, và thẻ sẽ tự cập nhật."
ShowToc: true
ShowReadingTime: false
ShowPostNavLinks: false
comments: false
updated: 2026-12-31
---

Nếu bạn điều hành một phòng khám, trạm cứu hộ hay nhóm cứu hộ và muốn cho thấy bạn đứng về phía
những chú mèo, bạn có thể thêm một tấm **thẻ StrayCats** nhỏ vào trang web của bạn. Thẻ chạy
được trên mọi trang web (WordPress, Wix, Squarespace, Hugo hay HTML thuần), không tốn phí, và bạn
không bao giờ phải cập nhật: khi lời giới thiệu hay logo của dự án thay đổi, thẻ của bạn cũng
thay đổi theo.

![Logo StrayCats](../../images/straycats-card-logo.webp "Logo StrayCats trên tấm thẻ: một chú mèo xám ngực trắng đang nằm nghỉ trước cảnh hoàng hôn.")

## Thẻ là gì

Tấm thẻ là một đoạn code nhỏ hiển thị logo StrayCats, một câu mô tả và một liên kết đến trang web
này. Thẻ không dùng cookie, không theo dõi khách truy cập của bạn và không tải gì ngoài phần chữ
của thẻ và logo từ trang web này. Nếu thẻ không tải được, khách của bạn vẫn thấy một liên kết đơn
giản.

## Sao chép và dán

Dán đoạn này vào chỗ bạn muốn thẻ xuất hiện (chân trang, trang “Giới thiệu”, thanh bên):

```html
<straycats-card lang="vi">
  <a href="https://straycats.love/vi/">Dự án StrayCats</a>
</straycats-card>
<script src="https://straycats.love/card.js" async></script>
```

Nếu muốn phiên bản nhỏ hơn, gói trong một dòng, hợp với chân trang:

```html
<straycats-card lang="vi" variant="compact">
  <a href="https://straycats.love/vi/">Dự án StrayCats</a>
</straycats-card>
<script src="https://straycats.love/card.js" async></script>
```

Cho điện thoại và cột hẹp, phiên bản cỡ vừa giữ logo nằm cạnh một mô tả ngắn:

```html
<straycats-card lang="vi" variant="medium">
  <a href="https://straycats.love/vi/">Dự án StrayCats</a>
</straycats-card>
<script src="https://straycats.love/card.js" async></script>
```

Dòng nằm bên trong thẻ HTML là phương án dự phòng: đó là thứ khách truy cập sẽ thấy nếu trình duyệt
của họ chặn script, và nó được thay bằng tấm thẻ ngay khi thẻ tải xong. Bạn có thể dán dòng
`<script>` nhiều lần, hoặc dùng nhiều thẻ trên cùng một trang; mọi thứ vẫn hoạt động.

## Tùy chọn

Thêm các tùy chọn này vào thẻ `<straycats-card>`, ví dụ `<straycats-card lang="vi" variant="compact">`.

| Tùy chọn | Giá trị | Mặc định |
|---|---|---|
| `lang` | `en`, `es` hoặc `vi` | ngôn ngữ trang của bạn, nếu không thì `en` |
| `variant` | `card` (logo, mô tả và liên kết), `medium` (nhỏ hơn, luôn xếp cạnh nhau, làm cho điện thoại và cột hẹp) hoặc `compact` (một dòng) | `card` |
| `theme` | `light`, `dark` hoặc `auto` (theo thiết bị của khách truy cập) | `auto` |

## Phối màu cho hợp

Tấm thẻ có sẵn màu sáng và màu tối hài hòa. Để hợp với trang web của bạn, hãy đặt bất kỳ giá trị
nào dưới đây trong CSS:

```css
straycats-card {
  --straycats-bg: #ffffff;       /* nền thẻ */
  --straycats-border: #e3d9cc;   /* viền thẻ */
  --straycats-text: #2b2623;     /* chữ */
  --straycats-accent: #8a4b12;   /* màu liên kết */
}
```

Hãy giữ màu liên kết đủ đậm (hoặc đủ sáng trên nền tối) để dễ đọc. Logo luôn nằm trên một ô nền
màu kem riêng, nên đặt trên nền nào cũng đẹp.

## Bạn dùng Hugo?

Lưu đoạn này thành `layouts/_partials/straycats-card.html` (hoặc `layouts/partials/` với Hugo bản
cũ):

```go-html-template
<straycats-card lang="{{ site.Language.Lang }}">
  <a href="https://straycats.love/vi/">Dự án StrayCats</a>
</straycats-card>
<script src="https://straycats.love/card.js" async></script>
```

Sau đó thêm một dòng vào chỗ bạn muốn thẻ xuất hiện, ví dụ trong mẫu chân trang:

```go-html-template
{{ partial "straycats-card.html" . }}
```

## Câu hỏi

Nếu có gì hiển thị không ổn, hoặc bạn muốn một kiểu dáng khác, [hãy liên lạc](/involve/). Cảm ơn
bạn đã giúp thêm nhiều người nhìn thấy những chú mèo không của riêng ai.
