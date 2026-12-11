# Transform Functions -- IBM MQ connector 3.2.4

Complete list of the 62 built-in functions in the connector's transform-functions metadata (`pubsubplus-connector-transform-functions-metadata.json`, bundled in connector `3.2.4`). Nothing here was executed; signatures and descriptions are copied from that metadata. Back to the guide: [doc.md](doc.md#transform-expression-syntax).

Call a function in a transform expression as `#functionName(args)`, e.g. `#joinString('/', source['payload']['a'], source['payload']['b'])`.

- A parameter marked `*` must be a constant (literal) value (metadata `parameterType: constant`).
- Flags: **experimental** / **deprecated** = metadata `releaseStage`; **self-managed only** = the metadata lists the `self_managed` platform but not `solace_cloud` (available to this connector, not to Solace Cloud).
- Array-typed final parameters (`String[]`, `Object[]`) are shown as the metadata gives them; the vendor sample calls `#joinString(delimiter, a, b)` with separate arguments. Other call shapes were not tested.

## String (21)

| Function | Signature | Description | Flags |
|---|---|---|---|
| `#concatString` | `concatString(String[] inputs) -> String` | Concatenates an array of strings |  |
| `#convertAnyToJsonString` | `convertAnyToJsonString(Object input) -> String` | Converts an object to its JSON string representation. |  |
| `#getCharFromStringByIndex` | `getCharFromStringByIndex(String input, Number* index) -> char` | Returns the character at the specified index. |  |
| `#getIndexOfSubstringFromString` | `getIndexOfSubstringFromString(String input, String* substring) -> Number` | Finds the index of the first occurrence of the specified substring. |  |
| `#getLastIndexOfSubstringFromString` | `getLastIndexOfSubstringFromString(String input, String* substring) -> Number` | Finds the index of the last occurrence of the specified substring. |  |
| `#getLengthOfString` | `getLengthOfString(String input) -> Number` | Returns the length of the input string. |  |
| `#isStringContainsSubstring` | `isStringContainsSubstring(String input, String* substring) -> boolean` | Returns true if a substring is found in a string. | self-managed only |
| `#isStringEndsWithSuffix` | `isStringEndsWithSuffix(String input, String* suffix) -> boolean` | Returns true if a string ends with a suffix. | self-managed only |
| `#isStringNullOrEmpty` | `isStringNullOrEmpty(String input) -> boolean` | Returns true if a string is null or empty. | self-managed only |
| `#isStringStartsWithPrefix` | `isStringStartsWithPrefix(String input, String* prefix) -> boolean` | Returns true if a string starts with a prefix. | self-managed only |
| `#joinString` | `joinString(String* delimiter, String[] inputs) -> String` | Joins an array of strings with the specified delimiter. |  |
| `#lowerCaseString` | `lowerCaseString(String input) -> String` | Converts a string to lower case. |  |
| `#maskString` | `maskString(String input, String* mask) -> String` | Masks a string. |  |
| `#maskStringByPosition` | `maskStringByPosition(String input, char mask, Number visibleCharCount) -> String` | Masks all but n characters in a string. |  |
| `#replaceStringByChar` | `replaceStringByChar(String input, char* oldChar, char* newChar) -> String` | Replaces oldChar with newChar in a string. |  |
| `#replaceStringBySubstring` | `replaceStringBySubstring(String input, String* substring, String* replacement) -> String` | Replaces a substring with newString in a string. |  |
| `#splitString` | `splitString(String input, String* delimiter, Number* numSplits) -> String[]` | Splits a string by a delimiter. |  |
| `#splitStringToArray` | `splitStringToArray(String input, String* delimiter, Number* numSplits) -> String[]` | Splits a string by a delimiter to an array of substrings. | experimental |
| `#substringString` | `substringString(String input, Number* startIdx, Number* length) -> String` | Extracts a substring from a string. |  |
| `#trimString` | `trimString(String input) -> String` | Removes whitespace from both ends of a string. |  |
| `#upperCaseString` | `upperCaseString(String input) -> String` | Converts a string to upper case. |  |

## Array (14)

| Function | Signature | Description | Flags |
|---|---|---|---|
| `#addArrayElementAt` | `addArrayElementAt(Array input, Number index, Object value) -> Array` | Inserts an element at the specified index in the input array. | experimental |
| `#appendArrayElements` | `appendArrayElements(Array input, Object[] values) -> Array` | Appends provided elements to the end of an array. | experimental |
| `#calculateAverageFromNumberArray` | `calculateAverageFromNumberArray(Number[] input) -> Number` | Calculates the average of all numeric elements in the array. |  |
| `#calculateSumFromNumberArray` | `calculateSumFromNumberArray(Number[] input) -> Number` | Calculates the sum of all numeric elements in the array. |  |
| `#createArray` | `createArray() -> Array` | Creates a new empty array. | experimental |
| `#fillArray` | `fillArray(Object input, Number* repetitions) -> Array` | Creates an array filled with a repeated value. | experimental |
| `#getElementFromArrayByIndex` | `getElementFromArrayByIndex(Array input, Number* index) -> Object` | Returns the element at the specified index from the input array. |  |
| `#getFirstElementFromArray` | `getFirstElementFromArray(Array input) -> Object` | Returns the first element from the input array. |  |
| `#getLastElementFromArray` | `getLastElementFromArray(Array input) -> Object` | Returns the last element from the input array. |  |
| `#getMaximumFromNumberArray` | `getMaximumFromNumberArray(Number[] input) -> Number` | Returns the maximum numeric value from the array. |  |
| `#getMinimumFromNumberArray` | `getMinimumFromNumberArray(Number[] input) -> Number` | Returns the minimum numeric value from the array. |  |
| `#getSizeOfArray` | `getSizeOfArray(Array input) -> Number` | Returns the number of elements in the array. |  |
| `#isArrayContainsAnyString` | `isArrayContainsAnyString(String[] input, String value) -> boolean` | Checks whether the array contains the specified string value. |  |
| `#joinArrayToString` | `joinArrayToString(Array input, String* delimiter) -> String` | Joins all elements of an array into a single string using a delimiter. |  |

## Numeric (5)

| Function | Signature | Description | Flags |
|---|---|---|---|
| `#absoluteNumber` | `absoluteNumber(Number input) -> Number` | Returns the absolute value of a number. |  |
| `#ceilingNumberToDouble` | `ceilingNumberToDouble(Number input) -> Number` | Rounds up a number to the nearest whole value. |  |
| `#floorNumberToDouble` | `floorNumberToDouble(Number input) -> Number` | Rounds down a number to the nearest whole value. |  |
| `#maskNumber` | `maskNumber(Number input, Number* mask) -> Number` | Masks a number. | deprecated |
| `#roundNumberToLong` | `roundNumberToLong(Number input) -> Number` | Rounds a number to the closest whole number. |  |

## Conversion (9)

| Function | Signature | Description | Flags |
|---|---|---|---|
| `#convertBooleanToString` | `convertBooleanToString(boolean input) -> String` | Converts a boolean value to a string. |  |
| `#convertNumberToString` | `convertNumberToString(Number input) -> String` | Converts a number to a string. |  |
| `#convertStringToNumber` | `convertStringToNumber(String input) -> Number` | Converts a string to a number. |  |
| `#decodeStringByBase64` | `decodeStringByBase64(String input) -> String` | Decodes a Base64-encoded string. |  |
| `#decodeStringByBase64Mime` | `decodeStringByBase64Mime(String input) -> String` | Decodes a MIME type Base64-encoded string. |  |
| `#decodeStringByBase64Url` | `decodeStringByBase64Url(String input) -> String` | Decodes a Base64-encoded string with URL-safe alphabet. |  |
| `#encodeStringByBase64` | `encodeStringByBase64(String input) -> String` | Encodes a string to Base64. |  |
| `#encodeStringByBase64Mime` | `encodeStringByBase64Mime(String input) -> String` | Encodes a string to MIME type Base64. |  |
| `#encodeStringByBase64Url` | `encodeStringByBase64Url(String input) -> String` | Encodes a string to Base64 with URL-safe alphabet. |  |

## DateTime (13)

| Function | Signature | Description | Flags |
|---|---|---|---|
| `#convertEpochMicrosToIso8601UtcString` | `convertEpochMicrosToIso8601UtcString(Number input) -> String` | Converts epoch microseconds to UTC timestamp. |  |
| `#convertEpochMicrosToStringByPattern` | `convertEpochMicrosToStringByPattern(Number input, String* offset, String* pattern, String* locale) -> String` | Converts epoch microseconds to custom formatted string. |  |
| `#convertEpochMillisToIso8601UtcString` | `convertEpochMillisToIso8601UtcString(Number input) -> String` | Converts epoch milliseconds to UTC timestamp. |  |
| `#convertEpochMillisToStringByPattern` | `convertEpochMillisToStringByPattern(Number input, String* offset, String* pattern, String* locale) -> String` | Converts epoch milliseconds to custom formatted string. |  |
| `#convertEpochSecondsToIso8601UtcString` | `convertEpochSecondsToIso8601UtcString(Number input) -> String` | Converts epoch seconds to UTC timestamp. |  |
| `#convertEpochSecondsToStringByPattern` | `convertEpochSecondsToStringByPattern(Number input, String* offset, String* pattern, String* locale) -> String` | Converts epoch seconds to custom formatted string. |  |
| `#convertIso8601StringToEpochMicros` | `convertIso8601StringToEpochMicros(String input) -> Number` | Converts ISO 8601 String timestamp to epoch microseconds. |  |
| `#convertIso8601StringToEpochMillis` | `convertIso8601StringToEpochMillis(String input) -> Number` | Converts ISO 8601 String timestamp to epoch milliseconds. |  |
| `#convertIso8601StringToEpochSeconds` | `convertIso8601StringToEpochSeconds(String input) -> Number` | Converts ISO 8601 String timestamp to epoch seconds. |  |
| `#currentEpochMicrosecondsLong` | `currentEpochMicrosecondsLong() -> Number` | Returns the current number of microseconds since the epoch (1970-01-01T00:00:00Z) |  |
| `#currentEpochMillisecondsLong` | `currentEpochMillisecondsLong() -> Number` | Returns the current number of milliseconds since the epoch (1970-01-01T00:00:00Z) |  |
| `#currentEpochSecondsLong` | `currentEpochSecondsLong() -> Number` | Returns the current number of seconds since the epoch (1970-01-01T00:00:00Z) |  |
| `#currentUtcZonedDateTime` | `currentUtcZonedDateTime() -> String` | Returns the current date and time in UTC |  |
