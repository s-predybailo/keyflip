use std::collections::HashMap;
use std::sync::LazyLock;

/// US QWERTY → Russian ЙЦУКЕН letter keys only.
/// Digits, spaces, and punctuation stay unchanged (per MVP spec).
const EN_TO_RU: &[(&str, &str)] = &[
    ("`", "ё"),
    ("q", "й"),
    ("w", "ц"),
    ("e", "у"),
    ("r", "к"),
    ("t", "е"),
    ("y", "н"),
    ("u", "г"),
    ("i", "ш"),
    ("o", "щ"),
    ("p", "з"),
    ("a", "ф"),
    ("s", "ы"),
    ("d", "в"),
    ("f", "а"),
    ("g", "п"),
    ("h", "р"),
    ("j", "о"),
    ("k", "л"),
    ("l", "д"),
    ("z", "я"),
    ("x", "ч"),
    ("c", "с"),
    ("v", "м"),
    ("b", "и"),
    ("n", "т"),
    ("m", "ь"),
];

fn cyrillic_upper(c: char) -> char {
    c.to_uppercase().next().unwrap_or(c)
}

fn build_maps() -> (HashMap<char, char>, HashMap<char, char>) {
    let mut en_to_ru = HashMap::new();
    let mut ru_to_en = HashMap::new();

    for &(en, ru) in EN_TO_RU {
        let en_lower = en.chars().next().unwrap();
        let ru_lower = ru.chars().next().unwrap();
        en_to_ru.insert(en_lower, ru_lower);
        ru_to_en.insert(ru_lower, en_lower);

        if en_lower.is_ascii_alphabetic() {
            let en_upper = en_lower.to_ascii_uppercase();
            let ru_upper = cyrillic_upper(ru_lower);
            en_to_ru.insert(en_upper, ru_upper);
            ru_to_en.insert(ru_upper, en_upper);
        } else if en == "`" {
            en_to_ru.insert('~', 'Ё');
            ru_to_en.insert('Ё', '~');
        }
    }

    (en_to_ru, ru_to_en)
}

static EN_TO_RU_MAP: LazyLock<HashMap<char, char>> = LazyLock::new(|| build_maps().0);
static RU_TO_EN_MAP: LazyLock<HashMap<char, char>> = LazyLock::new(|| build_maps().1);

pub fn en_to_ru(c: char) -> Option<char> {
    EN_TO_RU_MAP.get(&c).copied()
}

pub fn ru_to_en(c: char) -> Option<char> {
    RU_TO_EN_MAP.get(&c).copied()
}

pub fn is_latin_layout_char(c: char) -> bool {
    en_to_ru(c).is_some()
}

pub fn is_cyrillic_layout_char(c: char) -> bool {
    ru_to_en(c).is_some()
}
