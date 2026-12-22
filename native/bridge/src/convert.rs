//! JSON values to Godot variants and back, so that plain serde types cross the border without a
//! hand written converter for each of them. Whole numbers stay whole numbers.

use godot::builtin::{Array, GString, VarDictionary, Variant, VariantType};
use godot::meta::ToGodot;
use serde::Serialize;
use serde::de::DeserializeOwned;
use serde_json::{Map, Number, Value};

pub fn to_variant(value: &impl Serialize) -> Variant {
    match serde_json::to_value(value) {
        Ok(value) => from_json(&value),
        Err(error) => {
            godot::global::godot_error!("cannot hand over a value: {error}");
            Variant::nil()
        }
    }
}

pub fn to_dictionary(value: &impl Serialize) -> VarDictionary {
    to_variant(value).try_to().unwrap_or_default()
}

pub fn from_variant<T: DeserializeOwned>(value: &Variant) -> Result<T, String> {
    serde_json::from_value(to_json(value)?).map_err(|error| error.to_string())
}

fn from_json(value: &Value) -> Variant {
    match value {
        Value::Null => Variant::nil(),
        Value::Bool(flag) => flag.to_variant(),
        Value::Number(number) => match number.as_i64() {
            Some(whole) => whole.to_variant(),
            None => number.as_f64().unwrap_or(0.0).to_variant(),
        },
        Value::String(text) => GString::from(text.as_str()).to_variant(),
        Value::Array(items) => {
            let items: Array<Variant> = items.iter().map(from_json).collect();
            items.to_variant()
        }
        Value::Object(fields) => {
            let mut dictionary = VarDictionary::new();
            for (key, value) in fields {
                dictionary.set(key.as_str(), &from_json(value));
            }
            dictionary.to_variant()
        }
    }
}

/// JSON knows one kind of number, so everything that was in a save file comes back from Godot as a
/// float. The rules want their whole numbers whole.
fn whole(number: f64) -> Option<Number> {
    let is_whole = number.fract() == 0.0 && number.abs() < f64::from(i32::MAX);
    is_whole.then(|| (number as i64).into())
}

fn to_json(value: &Variant) -> Result<Value, String> {
    let wrong = |_| format!("{value} does not fit");
    Ok(match value.get_type() {
        VariantType::NIL => Value::Null,
        VariantType::BOOL => Value::Bool(value.try_to().map_err(wrong)?),
        VariantType::INT => Value::Number(value.try_to::<i64>().map_err(wrong)?.into()),
        VariantType::FLOAT => {
            let number: f64 = value.try_to().map_err(wrong)?;
            whole(number).or_else(|| Number::from_f64(number)).ok_or("not a number")?.into()
        }
        VariantType::STRING | VariantType::STRING_NAME => {
            Value::String(value.stringify().to_string())
        }
        VariantType::VECTOR2I => {
            let cell: godot::builtin::Vector2i = value.try_to().map_err(wrong)?;
            Value::Array(vec![cell.x.into(), cell.y.into()])
        }
        VariantType::ARRAY => {
            let items: Array<Variant> = value.try_to().map_err(wrong)?;
            Value::Array(items.iter_shared().map(|item| to_json(&item)).collect::<Result<_, _>>()?)
        }
        VariantType::DICTIONARY => {
            let dictionary: VarDictionary = value.try_to().map_err(wrong)?;
            let mut fields = Map::new();
            for (key, value) in dictionary.iter_shared() {
                fields.insert(key.stringify().to_string(), to_json(&value)?);
            }
            Value::Object(fields)
        }
        other => return Err(format!("{other:?} cannot be handed over")),
    })
}
