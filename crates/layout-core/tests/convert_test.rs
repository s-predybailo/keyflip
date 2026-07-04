use layout_core::{convert, convert_with_direction, detect_direction, Direction};

#[test]
fn ghbdtn_to_privet() {
    assert_eq!(convert("Ghbdtn"), "Привет");
}

#[test]
fn privet_to_ghbdtn() {
    assert_eq!(convert("Привет"), "Ghbdtn");
}

#[test]
fn preserves_spaces_and_punctuation() {
    assert_eq!(convert("Ghbdtn, vbh!"), "Привет, мир!");
}

#[test]
fn empty_string() {
    assert_eq!(convert(""), "");
}

#[test]
fn detect_direction_latin() {
    assert_eq!(detect_direction("Ghbdtn"), Direction::EnToRu);
}

#[test]
fn detect_direction_cyrillic() {
    assert_eq!(detect_direction("Привет"), Direction::RuToEn);
}

#[test]
fn explicit_direction() {
    assert_eq!(
        convert_with_direction("Ghbdtn", Direction::EnToRu),
        "Привет"
    );
    assert_eq!(
        convert_with_direction("Привет", Direction::RuToEn),
        "Ghbdtn"
    );
}

#[test]
fn digits_unchanged() {
    assert_eq!(convert("123"), "123");
}
