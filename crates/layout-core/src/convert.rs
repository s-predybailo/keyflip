use crate::mapping::{en_to_ru, is_cyrillic_layout_char, is_latin_layout_char, ru_to_en};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Direction {
    EnToRu,
    RuToEn,
}

/// Detect conversion direction from character distribution.
pub fn detect_direction(text: &str) -> Direction {
    let mut latin = 0u32;
    let mut cyrillic = 0u32;

    for c in text.chars() {
        if is_latin_layout_char(c) {
            latin += 1;
        } else if is_cyrillic_layout_char(c) {
            cyrillic += 1;
        }
    }

    if latin >= cyrillic {
        Direction::EnToRu
    } else {
        Direction::RuToEn
    }
}

pub fn convert_with_direction(text: &str, direction: Direction) -> String {
    text.chars()
        .map(|c| match direction {
            Direction::EnToRu => en_to_ru(c).unwrap_or(c),
            Direction::RuToEn => ru_to_en(c).unwrap_or(c),
        })
        .collect()
}

/// Convert text using auto-detected direction.
pub fn convert(text: &str) -> String {
    convert_with_direction(text, detect_direction(text))
}
