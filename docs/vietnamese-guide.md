# Vietnamese translation guide

Shared rules for every `.vi.md` page, `i18n/vi.yaml` and other Vietnamese text on the site.
The English page is the source; the Spanish page shows how a translation is set up.
A native speaker's corrections win over anything here: change this file first, then the pages.

## Voice

- David speaks as **mình** and calls the reader **bạn**. Never "tôi", "chúng tôi" or "quý vị".
  Interface text (buttons, labels) needs no pronoun, or uses "bạn".
- Warm, plain, everyday Vietnamese that reads well in both the north and the south. Translate the
  meaning, not the word order. No advertising tone and no slang.
- Keep David's hedges. "Could", "the idea is" and "isn't built yet" become *có thể*, *ý tưởng là*,
  *chưa được xây dựng*. Never make a feature sound as if it exists when the English doesn't.
- Say exactly what the English says: no added facts, no local examples, nothing left out.
- "Mình" can also mean "oneself". Where it could be read as David ("mèo của mình"), write "của bạn"
  or reword.
- Cats: **chú mèo**, **cô mèo**, **bé mèo**, or just the name. Avoid "nó" for a named cat, and
  avoid "con vật". Use a gendered word only where the English or Spanish page makes the sex clear.
  Lucia, Mika Ella and Ciccio are female. Saibo is male.
- The Saibo page is a memorial: simple and quiet. Use "mất" or "qua đời", never "chết", for Saibo.
- People have no stated gender unless the English gives one: use "người ấy", "họ" or the role.

## Word list

| English | Vietnamese |
|---|---|
| stray (cat) | mèo vô chủ |
| feral cat | mèo hoang (sợ người) at first mention, then mèo hoang |
| the cats nobody owns | những chú mèo không của riêng ai |
| pet cat | mèo nhà |
| lost / missing cat | mèo đi lạc / mèo bị lạc, mèo mất tích |
| to abandon, dump | bỏ rơi |
| owner | chủ, người chủ |
| caretaker, caregiver, custodian | người chăm sóc |
| people who feed cats | người cho mèo ăn |
| shelter / rescuer | trạm cứu hộ / người cứu hộ |
| to adopt / rehome | nhận nuôi / tìm nhà mới |
| colony | đàn mèo |
| neuter, spay, sterilise | triệt sản |
| TNR | TNR (bắt – triệt sản – thả về) at first mention, then TNR |
| vet / vet clinic | bác sĩ thú y / phòng khám thú y |
| vaccination / deworming | tiêm phòng / tẩy giun |
| microchip | microchip (vi mạch) at first mention, then microchip |
| identity | danh tính |
| record, profile | hồ sơ |
| history / story | lịch sử / câu chuyện |
| encounter / meeting (as a concept) | lần gặp / làm quen |
| to meet a cat | gặp một chú mèo, làm quen với một chú mèo |
| tabby / calico / tortoiseshell / tuxedo | mèo mướp / mèo tam thể / mèo đồi mồi / mèo tuxedo |
| community cat | mèo cộng đồng |
| we (David and the reader) | chúng ta |
| care network | mạng lưới chăm sóc |
| claim (of ownership, of a fact) | lời khẳng định |
| paper collar / collar | vòng cổ giấy / vòng cổ |
| breakaway (collar) | tự bung |
| open source / open data | mã nguồn mở / dữ liệu mở |
| non-profit | phi lợi nhuận |
| privacy | quyền riêng tư |
| in the open, in public | công khai |
| app / prototype | ứng dụng / bản thử nghiệm |
| website | trang web |
| release, version | bản phát hành, phiên bản |

Keep in their original form: StrayCats, Saibo and all cat names, David Williston, Puerto Escondido,
GitHub, NotebookLM, Telegram, WhatsApp, Instagram, Ko-fi, code, version numbers and file names.
A name with a meaning gets a short gloss at first mention on a page when the English relies on the
meaning: Mountain Lion (Sư tử núi), Naranja (tiếng Tây Ban Nha nghĩa là "cam").
Vietnamese titles of site pages come from the table below, everywhere they are mentioned.

## Writing details

- Sentence case for titles and headings. Quotation marks: “ ”. In front matter, use straight outer
  quotes for YAML and “ ” inside.
- Dates: 16 tháng 9, 2026. Numbers: 1,5 (decimal comma), 1.000 (thousands). Metric units.
- Type accents as single composed characters (Unicode NFC), and tone marks the common way (hòa, thủy).
- Slugs are lowercase, without accents (đ becomes d).

## Page setup

- File: next to the English one, ending in `.vi.md`. Copy the front matter keys from the Spanish page
  (including `updated:`, `weight:`, `date:`, `ideas:`, hidden-page settings and `build:`), and
  translate `title`, `summary`, `question`, `placeholder`, and cover `alt` and `caption`.
  Translate comments into English. Leave out Spanish `aliases:`.
- Every shortcode, image, link and paragraph in the English page must be in the Vietnamese one.
  Translate `alt`, `alts` (keep the `|` separators and their number), `caption` and `title`.
- Link to other pages by their **English path** (`/ideas/paper-collar/`), never `/vi/...`.
  The site resolves them to Vietnamese.
- Headings that are link targets carry a fixed id, and links use that id:
  - about, "Listen to the idea": `{#nghe-y-tuong}`
  - the-building-blocks, "Listen: the whole idea in depth": `{#nghe-toan-bo-y-tuong}`
  - paper-collar, "Print your own": `{#tu-in-vong-co}`
  - paper-collar, safety comes first: `{#an-toan-la-tren-het}`
- Audio exists only in English and Spanish. Keep the English audio player and say in the text that the
  audio is in English ("bằng tiếng Anh").
- Vietnamese collar PDFs: `mau-vong-co-giay-a4.pdf` and `mau-vong-co-giay-letter.pdf`.
  A4 comes first: it is the paper size used in Vietnam.

## Pages: title and slug

| Page | Title | Slug |
|---|---|---|
| about | Giới thiệu | gioi-thieu |
| app | Ứng dụng đang được xây dựng | (none) |
| archives | Lưu trữ | (none) |
| c | Bạn gặp một chú mèo đeo vòng cổ StrayCats? | `url: "/vi/c/"` |
| change-history | Lịch sử thay đổi | lich-su-thay-doi |
| embed | Thêm thẻ StrayCats vào trang web của bạn | nhung-the |
| feedback | Góp ý | gop-y |
| involve | Tham gia | tham-gia |
| notebooklm | StrayCats: toàn bộ trang web (tiếng Việt) | notebooklm |
| press | Báo chí | bao-chi |
| saibo | Dành cho Saibo | (none) |
| search | Tìm kiếm | (none) |
| talk | Trò chuyện nhé | tro-chuyen |
| whats-new | Có gì mới | co-gi-moi |
| posts | Câu chuyện | (none) |
| posts/a-photo-is-an-introduction | Một tấm ảnh là một lời làm quen | mot-tam-anh-la-mot-loi-lam-quen |
| posts/all-talk-no-code | Chỉ nói, chưa viết code (tạm thời) | chi-noi-chua-viet-code |
| posts/large-colonies-i-dont-know-yet | Những đàn mèo lớn: điều mình chưa biết | nhung-dan-meo-lon |
| posts/many-names-one-cat | Ninja, Naranja hay Milo? Nhiều tên, một chú mèo | nhieu-ten-mot-chu-meo |
| posts/naming-the-thing | Đặt tên: StrayCats | dat-ten |
| posts/ninja-the-talk-of-the-town | Ninja, chú mèo ai cũng nhắc đến | ninja-chu-meo-ai-cung-nhac-den |
| posts/the-cat-outlives-us | Chú mèo ở lại lâu hơn người chăm sóc | chu-meo-o-lai-lau-hon-nguoi-cham-soc |
| posts/the-cats-nobody-owns | Những chú mèo không của riêng ai | nhung-chu-meo-khong-cua-rieng-ai |
| ideas | Ý tưởng | (none) |
| ideas/care-network | Mạng lưới chăm sóc | mang-luoi-cham-soc |
| ideas/cat-identity | Danh tính của mèo và nhiều cái tên | danh-tinh-cua-meo |
| ideas/education-and-awareness | Giáo dục và nâng cao nhận thức | giao-duc-va-nhan-thuc |
| ideas/encounters | Những lần gặp: mỗi lần gặp viết thêm câu chuyện | nhung-lan-gap |
| ideas/help-easier-than-dumping | Để việc tìm giúp đỡ dễ hơn việc bỏ rơi | tim-giup-do-de-hon-bo-roi |
| ideas/lost-and-found | Mèo vô chủ, mèo nhà, hay ở đâu đó giữa hai bên? | meo-vo-chu-hay-meo-nha |
| ideas/meeting-a-cat | Gặp một chú mèo | gap-mot-chu-meo |
| ideas/open-cat-identity | Nếu mỗi chú mèo đều có một danh tính mở? | danh-tinh-mo-cho-meo |
| ideas/open-data-and-tech | Dữ liệu mở và công nghệ | du-lieu-mo-va-cong-nghe |
| ideas/paper-collar | Vòng cổ giấy | vong-co-giay |
| ideas/paper-collar-spec | Vòng cổ giấy: bản đặc tả đầu tiên | dac-ta-vong-co-giay |
| ideas/privacy-and-safety | Quyền riêng tư và an toàn của động vật | quyen-rieng-tu-va-an-toan |
| ideas/the-building-blocks | Những thành phần cơ bản | nhung-thanh-phan-co-ban |
| ideas/when-a-cat-goes-missing | Khi một chú mèo mất tích | khi-mot-chu-meo-mat-tich |

## Tags

story: cau-chuyen · puerto-escondido: puerto-escondido · origins: khoi-nguon · care: cham-soc ·
community: cong-dong · tnr: tnr · concepts: khai-niem · model: mo-hinh · education: giao-duc ·
safety: an-toan · encounters: lan-gap · identity: danh-tinh · open-standard: tieu-chuan-mo ·
tech: cong-nghe · lost-and-found: that-lac · lost-pets: thu-cung-di-lac · meeting: lam-quen ·
open-source: ma-nguon-mo · data: du-lieu · ownership: chu-nuoi · prevention: phong-ngua ·
privacy: quyen-rieng-tu · principles: nguyen-tac · process: qua-trinh · name: ten ·
philosophy: triet-ly · colonies: dan-meo · question: cau-hoi · memory: ky-niem
