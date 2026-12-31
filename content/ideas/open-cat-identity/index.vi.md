---
title: "Nếu mỗi chú mèo đều có một danh tính mở?"
slug: "danh-tinh-mo-cho-meo"
date: 2026-10-21
weight: 250
tags: ["danh-tinh", "tieu-chuan-mo", "cong-nghe"]
summary: "Ý tưởng về một tiêu chuẩn mở để nhận dạng mèo: chiếc vòng cổ mà điện thoại nào cũng quét được, không cần ứng dụng, trên một nền tảng chung không công ty nào kiểm soát."
question: "Nếu gặp một chú mèo đeo chiếc vòng cổ như thế này, bạn có quét không, và bạn muốn thấy gì trên màn hình?"
updated: 2026-11-20
cover:
  image: "cover.jpg"
  alt: "Một chú mèo mướp pha trắng đang ngước nhìn lên, đeo vòng cổ giấy họa tiết lá, bên cạnh ba mẫu vòng cổ giấy hai mặt (lá cây, hoa anh đào và đêm đầy sao), mỗi mẫu có một mặt là họa tiết và mặt kia là thông tin nhận dạng StrayCats"
  caption: "Hình minh họa ý tưởng, không phải ảnh chụp và không phải sản phẩm thật: chiếc vòng cổ hai mặt, một mặt có họa tiết để đeo hằng ngày, mặt kia là thông tin nhận dạng StrayCats."
---

*Ý tưởng về một tiêu chuẩn mở, dùng chung cho toàn thế giới, để nhận dạng mèo.*

Hàng triệu chú mèo đang sống giữa chúng ta. Có những bé là mèo nhà được yêu thương, có những bé là mèo vô chủ, và nhiều bé được vài người cùng chăm sóc mà có khi họ còn chẳng biết nhau.

Khi ai đó gặp một chú mèo, không phải lúc nào cũng dễ biết đó là chú mèo nào.

Microchip (vi mạch) có ích, nhưng cần máy quét chuyên dụng. Vòng cổ và thẻ tên thì dễ nhận ra hơn, nhưng có thể rơi mất, bị hỏng, hoặc ghi thông tin liên lạc đã cũ.

**Nếu chúng ta cùng tạo ra một tiêu chuẩn mở để nhận dạng mèo mà ai cũng dùng được thì sao?**

## Ý tưởng

Hãy hình dung một chiếc vòng cổ cho mèo đơn giản, rẻ tiền, tự bung khi bị mắc, bên trong có một thẻ NFC tí hon và bên ngoài in một mã QR.

Ai đó gặp một chú mèo đeo chiếc vòng ấy và chạm điện thoại vào thẻ:

- Nếu máy đã cài ứng dụng StrayCats, thẻ sẽ mở thẳng trong ứng dụng.
- Nếu chưa, một trang web sẽ mở ra. Chỉ cần nhìn qua là biết chú mèo có đang được báo mất tích hay không. Người ấy có thể liên lạc với người chăm sóc qua một kênh trung gian, không bao giờ để lộ thông tin liên lạc. Trang cũng hướng dẫn cách tải ứng dụng.

Không cần ứng dụng cũng giúp được.

Tùy vào những gì người chăm sóc chọn chia sẻ, trang này có thể gồm:

- Tên, ảnh và đặc điểm nhận dạng của chú mèo.
- Chú mèo có nhà hay sống trong cộng đồng.
- Thông tin y tế quan trọng.
- Cách liên lạc với chủ hoặc người chăm sóc.
- Cách báo tin đã nhìn thấy chú mèo hoặc báo một điều đáng lo.

Và còn một khả năng thú vị: **ngay cả khi vòng cổ bị rơi, người nhặt được vẫn có thể quét và giúp trả vòng về cho người chăm sóc chú mèo.**

Mình hình dung cả một dải lựa chọn. Ở một đầu là dải giấy rẻ tiền, dùng một lần cho mèo vô chủ, để giúp tìm ra chủ của bé. Ở đầu kia là chiếc vòng cổ bền chắc cho chính chú mèo của bạn. Dù là loại nào, ai cũng có thể biết đó là chú mèo nào khi bé bị lạc, bị thương hay đã qua đời. Mình đã bắt đầu viết bản nháp [đặc tả vòng cổ giấy](/ideas/paper-collar-spec/).

Bạn thậm chí có thể mua một tờ in nhiều vòng cổ giấy, dùng điện thoại ghi dữ liệu vào từng thẻ, rồi khóa thẻ lại. Thẻ có thể bị sao chép, và điều đó không sao cả: chẳng ai được lợi gì khi sao chép thẻ của một chú mèo. Nếu có gì thay đổi hoặc vòng bị hỏng, cứ bỏ đi và dùng chiếc mới. Vòng cổ rẻ tiền là để như vậy.

## Một tiêu chuẩn mở, không phải thêm một sản phẩm độc quyền

Mục tiêu không phải là để StrayCats trở thành nhà sản xuất vòng cổ.

Bản đặc tả chuẩn hóa thiết bị, chứ không phải dữ liệu: vòng cổ mang một thẻ NFC tiêu chuẩn mà điện thoại nào cũng đọc và ghi được. Cách ghi dữ liệu vào thẻ là để mở. Mọi người có thể ghi theo cách họ muốn.

Vậy nên ai cũng có thể làm vòng cổ theo bản đặc tả, ở nhiều mức giá khác nhau, và tất cả sẽ hoạt động như nhau. Trạm cứu hộ, bác sĩ thú y, tổ chức cứu hộ và lập trình viên độc lập cũng có thể xây dựng thêm trên nền đó.

## Vì sao là mã nguồn mở

StrayCats là mã nguồn mở để ai cũng có thể xem, tự kiểm chứng nó làm gì và tin tưởng nó. Và để ai cũng có thể góp sức làm cho nó tốt hơn.

Mở không phải là để mọi người tách ra thành các mạng lưới riêng. Mình muốn có một nền tảng chung, dành cho tất cả mọi người, vì đó là nơi những chú mèo và người chăm sóc kết nối với nhau. Nền tảng ấy không bao giờ được để một công ty chạy theo lợi nhuận kiểm soát.

Mã nguồn được cấp phép theo [GNU Affero General Public License v3.0](https://github.com/david-williston/straycats/blob/main/LICENSE) (AGPL-3.0), giấy phép giúp giữ đúng điều đó: ai sửa đổi mã nguồn và vận hành nó như một dịch vụ đều phải công bố những thay đổi đó theo cùng giấy phép.

## Còn microchip hiện có thì sao?

Microchip cấy dưới da đã được dùng phổ biến, và không có lý do gì để thay thế. Microchip cho thú cưng theo một tiêu chuẩn toàn cầu (ISO 11784/11785). Nhưng theo mình biết, chúng hoạt động ở tần số vô tuyến thấp (134,2 kHz), còn NFC trên điện thoại hoạt động ở 13,56 MHz. Vậy nên khác biệt nằm ở tần số, không chỉ ở kích thước ăng-ten, và điện thoại không đọc được microchip nếu không gắn thêm đầu đọc.

Chip phải do bác sĩ thú y tiêm vào, tốn tiền, và cần máy quét chuyên dụng. Thông tin đăng ký lại nằm rải rác ở nhiều cơ sở dữ liệu riêng biệt. Thẻ NFC thì rẻ, đáng tin cậy, theo tiêu chuẩn chung và linh hoạt. Chúng dễ gắn vào vòng cổ, và điện thoại thông minh nào cũng đọc được. Đó là lý do mình nghĩ vòng cổ nên có NFC.

Chúng ta vẫn có thể liên kết số microchip của một chú mèo với cùng hồ sơ ấy. Khi đó, bác sĩ thú y có máy quét microchip và người hàng xóm có điện thoại đều có thể tìm đến cùng một danh tính, với các biện pháp bảo vệ quyền riêng tư và kiểm soát truy cập phù hợp.

Điều quan trọng là danh tính của chú mèo, không phải thiết bị dùng để nhận dạng bé.

## Một chú mèo, nhiều người chăm sóc

Ý tưởng này đặc biệt thú vị với những chú mèo cộng đồng.

Một chú mèo có thể có vài cái tên, được vài nhà cho ăn, và thỉnh thoảng được các bác sĩ thú y khác nhau chữa trị.

Không nhất thiết có ai là chủ của bé, nhưng nhiều người thật lòng quan tâm bé có được khỏe mạnh, bình an hay không.

StrayCats có thể giúp kết nối những mối quan hệ ấy mà không đòi hỏi ai phải nhận mình là chủ.

Một lần quét có thể mở đầu cho sự kết nối giữa những người vốn đã cùng chăm sóc một chú mèo.

## Quyền riêng tư và an toàn rất quan trọng

Một hệ thống nhận dạng không bao giờ được tự động để lộ số điện thoại, địa chỉ nhà của ai đó, hay thông tin nhạy cảm về vị trí của một chú mèo.

Người chăm sóc cần được quyết định thông tin nào là công khai và người lạ có thể liên lạc với họ bằng cách nào.

Bản thân chiếc vòng cổ chỉ nên mang một mã nhận dạng, không mang thông tin cá nhân riêng tư.

Và vì vòng cổ mèo có thể bị mắc vào đồ vật, mọi thiết kế đều cần ưu tiên cơ chế tự bung an toàn, phù hợp.

## Đây có thể trở thành tiêu chuẩn toàn cầu không?

Đó là câu hỏi lớn hơn.

Công nghệ đã có sẵn. Thẻ NFC không đắt, mã QR gần như không tốn tiền để tạo, và điện thoại thông minh có ở khắp nơi.

Khó hơn là làm sao để nó dùng được cho tất cả mọi người: một bản đặc tả mở, hồ sơ danh tính đáng tin, cách quản trị có trách nhiệm, và một nền tảng chung luôn mở, vẫn hoạt động ngay cả khi từng doanh nghiệp riêng lẻ biến mất.

Có lẽ StrayCats có thể giúp các nhà sản xuất, lập trình viên phần mềm, tổ chức phúc lợi động vật và người chăm sóc cùng ngồi lại vì mục tiêu đó.

## Bạn nghĩ sao?

Đây là một ý tưởng còn ở giai đoạn đầu, không phải bản đặc tả hoàn chỉnh.

Mình đặc biệt mong được nghe từ những người làm trong lĩnh vực nhận dạng động vật, thú y, công nghệ NFC, sản xuất và cứu hộ động vật.

Có tiêu chuẩn nào sẵn có mà chúng ta nên dựa vào không? Còn vấn đề nào chúng ta chưa nghĩ tới? Và điều gì sẽ khiến một hệ thống nhận dạng mở thật sự hữu ích cho những chú mèo và những người chăm sóc chúng?

**Mục tiêu rất đơn giản: để mỗi chú mèo dễ được nhận ra, dễ được chăm sóc và dễ được kết nối hơn với những người đang để mắt đến bé.**
