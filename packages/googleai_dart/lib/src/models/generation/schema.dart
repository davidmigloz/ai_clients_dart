import '../copy_with_sentinel.dart';

/// Schema type.
enum SchemaType {
  /// Unspecified type.
  unspecified,

  /// String type.
  string,

  /// Number type.
  number,

  /// Integer type.
  integer,

  /// Boolean type.
  boolean,

  /// Array type.
  array,

  /// Object type.
  object,

  /// JSON null.
  nullType,
}

/// Converts string to SchemaType enum.
SchemaType schemaTypeFromString(String? value) {
  return switch (value?.toUpperCase()) {
    'STRING' => SchemaType.string,
    'NUMBER' => SchemaType.number,
    'INTEGER' => SchemaType.integer,
    'BOOLEAN' => SchemaType.boolean,
    'ARRAY' => SchemaType.array,
    'NULL' => SchemaType.nullType,
    'OBJECT' => SchemaType.object,
    _ => SchemaType.unspecified,
  };
}

/// Converts SchemaType enum to string.
String schemaTypeToString(SchemaType type) {
  return switch (type) {
    SchemaType.string => 'STRING',
    SchemaType.number => 'NUMBER',
    SchemaType.integer => 'INTEGER',
    SchemaType.boolean => 'BOOLEAN',
    SchemaType.array => 'ARRAY',
    SchemaType.nullType => 'NULL',
    SchemaType.object => 'OBJECT',
    SchemaType.unspecified => 'TYPE_UNSPECIFIED',
  };
}

/// Schema for structured data.
class Schema {
  /// Decimal int64 limit for maxProperties.
  final String? maxProperties;

  /// Decimal int64 limit for minProperties.
  final String? minProperties;

  /// Decimal int64 limit for maxLength.
  final String? maxLength;

  /// Decimal int64 limit for minLength.
  final String? minLength;

  /// Decimal int64 limit for maxItems.
  final String? maxItems;

  /// Decimal int64 limit for minItems.
  final String? minItems;

  /// Preferred property order.
  final List<String>? propertyOrdering;

  /// Inclusive upper bound.
  final double? maximum;

  /// Inclusive lower bound.
  final double? minimum;

  /// Example JSON value.
  final Object? example;

  /// Suggested default value.
  final Object? defaultValue;

  /// Regular expression for a string value.
  final String? pattern;

  /// Human-readable schema title.
  final String? title;

  /// Alternative schemas.
  final List<Schema>? anyOf;

  /// The type of the property.
  final SchemaType? type;

  /// Format hint (e.g., "int32", "date-time").
  final String? format;

  /// Description of the property.
  final String? description;

  /// Whether the value can be null.
  final bool? nullable;

  /// Enum values.
  final List<String>? enumValues;

  /// Items schema for array type.
  final Schema? items;

  /// Properties for object type.
  final Map<String, Schema>? properties;

  /// Required properties for object type.
  final List<String>? required;

  /// Creates a [Schema].
  const Schema({
    this.maxProperties,
    this.minProperties,
    this.maxLength,
    this.minLength,
    this.maxItems,
    this.minItems,
    this.propertyOrdering,
    this.maximum,
    this.minimum,
    this.example,
    this.defaultValue,
    this.pattern,
    this.title,
    this.anyOf,
    this.type,
    this.format,
    this.description,
    this.nullable,
    this.enumValues,
    this.items,
    this.properties,
    this.required,
  });

  /// Creates a [Schema] from JSON.
  factory Schema.fromJson(Map<String, dynamic> json) => Schema(
    maxProperties: json['maxProperties']?.toString(),
    minProperties: json['minProperties']?.toString(),
    maxLength: json['maxLength']?.toString(),
    minLength: json['minLength']?.toString(),
    maxItems: json['maxItems']?.toString(),
    minItems: json['minItems']?.toString(),
    propertyOrdering: (json['propertyOrdering'] as List?)?.cast<String>(),
    maximum: (json['maximum'] as num?)?.toDouble(),
    minimum: (json['minimum'] as num?)?.toDouble(),
    example: json['example'],
    defaultValue: json['default'],
    pattern: json['pattern'] as String?,
    title: json['title'] as String?,
    anyOf: (json['anyOf'] as List?)
        ?.map((e) => Schema.fromJson(e as Map<String, dynamic>))
        .toList(),
    type: json['type'] != null
        ? schemaTypeFromString(json['type'] as String?)
        : null,
    format: json['format'] as String?,
    description: json['description'] as String?,
    nullable: json['nullable'] as bool?,
    enumValues: (json['enum'] as List?)?.cast<String>(),
    items: json['items'] != null
        ? Schema.fromJson(json['items'] as Map<String, dynamic>)
        : null,
    properties: json['properties'] != null
        ? (json['properties'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, Schema.fromJson(v as Map<String, dynamic>)),
          )
        : null,
    required: (json['required'] as List?)?.cast<String>(),
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'maxProperties': ?maxProperties,
    'minProperties': ?minProperties,
    'maxLength': ?maxLength,
    'minLength': ?minLength,
    'maxItems': ?maxItems,
    'minItems': ?minItems,
    'propertyOrdering': ?propertyOrdering,
    'maximum': ?maximum,
    'minimum': ?minimum,
    'example': ?example,
    'default': ?defaultValue,
    'pattern': ?pattern,
    'title': ?title,
    'anyOf': ?anyOf?.map((e) => e.toJson()).toList(),
    if (type != null) 'type': schemaTypeToString(type!),
    if (format != null) 'format': format,
    if (description != null) 'description': description,
    if (nullable != null) 'nullable': nullable,
    if (enumValues != null) 'enum': enumValues,
    if (items != null) 'items': items!.toJson(),
    if (properties != null)
      'properties': properties!.map((k, v) => MapEntry(k, v.toJson())),
    if (required != null) 'required': required,
  };

  /// Creates a copy with replaced values.
  Schema copyWith({
    Object? maxProperties = unsetCopyWithValue,
    Object? minProperties = unsetCopyWithValue,
    Object? maxLength = unsetCopyWithValue,
    Object? minLength = unsetCopyWithValue,
    Object? maxItems = unsetCopyWithValue,
    Object? minItems = unsetCopyWithValue,
    Object? propertyOrdering = unsetCopyWithValue,
    Object? maximum = unsetCopyWithValue,
    Object? minimum = unsetCopyWithValue,
    Object? example = unsetCopyWithValue,
    Object? defaultValue = unsetCopyWithValue,
    Object? pattern = unsetCopyWithValue,
    Object? title = unsetCopyWithValue,
    Object? anyOf = unsetCopyWithValue,
    Object? type = unsetCopyWithValue,
    Object? format = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
    Object? nullable = unsetCopyWithValue,
    Object? enumValues = unsetCopyWithValue,
    Object? items = unsetCopyWithValue,
    Object? properties = unsetCopyWithValue,
    Object? required = unsetCopyWithValue,
  }) {
    return Schema(
      maxProperties: maxProperties == unsetCopyWithValue
          ? this.maxProperties
          : maxProperties as String?,
      minProperties: minProperties == unsetCopyWithValue
          ? this.minProperties
          : minProperties as String?,
      maxLength: maxLength == unsetCopyWithValue
          ? this.maxLength
          : maxLength as String?,
      minLength: minLength == unsetCopyWithValue
          ? this.minLength
          : minLength as String?,
      maxItems: maxItems == unsetCopyWithValue
          ? this.maxItems
          : maxItems as String?,
      minItems: minItems == unsetCopyWithValue
          ? this.minItems
          : minItems as String?,
      propertyOrdering: propertyOrdering == unsetCopyWithValue
          ? this.propertyOrdering
          : propertyOrdering as List<String>?,
      maximum: maximum == unsetCopyWithValue
          ? this.maximum
          : (maximum as num?)?.toDouble(),
      minimum: minimum == unsetCopyWithValue
          ? this.minimum
          : (minimum as num?)?.toDouble(),
      example: example == unsetCopyWithValue ? this.example : example,
      defaultValue: defaultValue == unsetCopyWithValue
          ? this.defaultValue
          : defaultValue,
      pattern: pattern == unsetCopyWithValue
          ? this.pattern
          : pattern as String?,
      title: title == unsetCopyWithValue ? this.title : title as String?,
      anyOf: anyOf == unsetCopyWithValue ? this.anyOf : anyOf as List<Schema>?,
      type: type == unsetCopyWithValue ? this.type : type as SchemaType?,
      format: format == unsetCopyWithValue ? this.format : format as String?,
      description: description == unsetCopyWithValue
          ? this.description
          : description as String?,
      nullable: nullable == unsetCopyWithValue
          ? this.nullable
          : nullable as bool?,
      enumValues: enumValues == unsetCopyWithValue
          ? this.enumValues
          : enumValues as List<String>?,
      items: items == unsetCopyWithValue ? this.items : items as Schema?,
      properties: properties == unsetCopyWithValue
          ? this.properties
          : properties as Map<String, Schema>?,
      required: required == unsetCopyWithValue
          ? this.required
          : required as List<String>?,
    );
  }
}
