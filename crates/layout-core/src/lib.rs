//! Keyboard layout conversion between US QWERTY and Russian ЙЦУКЕН.
//!
//! Example: `Ghbdtn` → `Привет`

mod convert;
mod mapping;

pub use convert::{convert, convert_with_direction, detect_direction, Direction};
pub use mapping::{en_to_ru, is_cyrillic_layout_char, is_latin_layout_char, ru_to_en};
