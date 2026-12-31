---
title: "Dữ liệu mở và công nghệ"
slug: "du-lieu-mo-va-cong-nghe"
date: 2026-10-03
updated: 2026-12-31
weight: 700
tags: ["ma-nguon-mo", "cong-nghe", "du-lieu"]
summary: "Vài suy nghĩ về cách ứng dụng có thể được xây dựng, vận hành và duy trì lâu dài dưới hình thức phi lợi nhuận."
question: "Ứng dụng, trang web hay thứ gì đó đơn giản hơn: ở nơi bạn sống, với sóng chập chờn và đủ loại điện thoại khác nhau, cách nào sẽ thật sự dùng được?"
---

## Ý tưởng

*Việc xây dựng đã bắt đầu! Sau một tháng [chỉ nói, chưa viết code](/posts/all-talk-no-code/), ứng dụng đầu tiên, rất đơn giản, đang [được xây dựng](/app/). Đây là những yêu cầu mà mình dự kiến:*

- **Mã nguồn mở**, theo giấy phép [AGPL-3.0](https://github.com/david-williston/straycats/blob/main/LICENSE).
- **Ưu tiên điện thoại**: hầu hết các lần nhìn thấy mèo là ở ngoài đường; một ứng dụng đa nền tảng hoặc một Progressive Web App (PWA) có thể dùng được cho cả iOS và Android.
- **Bộ dữ liệu mở, đã ẩn danh** cho các nhà nghiên cứu và chính quyền địa phương tìm hiểu về các quần thể động vật vô chủ.
- **Chi phí vận hành thấp** để dự án có thể sống được nhờ tiền quyên góp và tài trợ.
- **Hạ tầng tự chủ.** Giống như blog này, ứng dụng không nên phụ thuộc vào nền tảng của một mạng xã hội.
- **Bắt đầu thật nhanh.** Chỉ cần một biệt danh là đủ; không cần email hay mật khẩu cho đến khi ai đó muốn làm nhiều hơn (ví dụ, tham gia mạng lưới chăm sóc của một chú mèo).
- **Mèo thật trong mọi tấm ảnh.** Chính chiếc điện thoại có thể kiểm tra xem ảnh có chụp một chú mèo thật hay không, trước khi bất cứ thứ gì được tải lên.
- **Riêng tư ngay từ thiết kế.** Vị trí chính xác nằm lại trên điện thoại của mỗi người; chỉ có khu phố được chia sẻ, và ảnh không bao giờ được đăng dưới dạng liên kết mở.
- **Dùng được khi sóng yếu.** Nhiều chú mèo đường phố sống ở nơi sóng chập chờn, nên việc làm quen với một chú mèo cần dùng được khi không có mạng và đồng bộ sau.
- **Những tấm thẻ dễ gửi đi.** Thẻ của một chú mèo nên dễ gửi qua tin nhắn, và hiển thị đẹp cả với người chưa có ứng dụng.
- **Nhiều ngôn ngữ ngay từ đầu,** bắt đầu với tiếng Anh và tiếng Tây Ban Nha.

## Phiên bản đầu tiên hiện làm được gì

Ứng dụng có tiếng Anh và tiếng Tây Ban Nha, và bạn có thể đăng nhập bằng Google. Hồ sơ mèo của mỗi người được lưu trực tuyến, là riêng tư của người đó, với các quy tắc ngăn người khác truy cập. Chủ dự án có quyền xem hồ sơ của mọi người, chỉ xem chứ không sửa, để vận hành dự án. Ảnh không bao giờ công khai. Mã nguồn của ứng dụng là mã nguồn mở. {{< app-link >}}

## Những câu hỏi còn bỏ ngỏ

- Nên làm gì trước: ứng dụng gốc cho từng hệ điều hành, framework đa nền tảng hay PWA?
- Bao nhiêu việc có thể làm ngay trên điện thoại (nhận ra một chú mèo, đối chiếu bé với hồ sơ đã có), để ít dữ liệu phải rời khỏi máy hơn?
- Về lâu dài, dự án nên được quản trị và cấp kinh phí như thế nào?
- Bạn là lập trình viên hay nhà thiết kế và muốn giúp một tay? [Nhắn cho mình nhé!](/feedback/)
