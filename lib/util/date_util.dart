/// return last date of the month
///
DateTime getLastDateOfMonth({DateTime? date}) {
  final DateTime dateNow = date ?? DateTime.now();
  return DateTime(dateNow.year, dateNow.month + 1, 0);
}

/// return next last date of the month
///
DateTime getNextMonthLastDate(DateTime date) {
  return DateTime(date.year, date.month + 2, 0);
}

/// Return a date with a time of `00:00:00`
/// according to the given parameter [date]
///
DateTime resetTime(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}


/// Simplify Date
/// expected date format YYYY-MM-DD
///
Map<String, dynamic> dateSimplified(String date) {
  final List<String> firstSplit = date.split(' ');
  final List<String> dateItems = firstSplit[0].split('-');

  return <String, dynamic>{
    'YYYY': dateItems[0],
    'MM': getMonth(int.parse(dateItems[1])),
    'DD': dateItems[2],
  };
}

String getMonth(int monthNumber) {
  switch (monthNumber) {
    case 1:
      return 'JAN';
    case 2:
      return 'FEB';
    case 3:
      return 'MAR';
    case 4:
      return 'APR';
    case 5:
      return 'MAY';
    case 6:
      return 'JUN';
    case 7:
      return 'JUL';
    case 8:
      return 'AUG';
    case 9:
      return 'SEP';
    case 10:
      return 'OCT';
    case 11:
      return 'NOV';
    case 12:
      return 'DEC';
    default:
      return 'N/A';
  }
}

String getFullMonth(int monthNumber) {
  switch (monthNumber) {
    case 1:
      return 'January';
    case 2:
      return 'February';
    case 3:
      return 'March';
    case 4:
      return 'April';
    case 5:
      return 'May';
    case 6:
      return 'June';
    case 7:
      return 'July';
    case 8:
      return 'August';
    case 9:
      return 'September';
    case 10:
      return 'October';
    case 11:
      return 'November';
    case 12:
      return 'December';
    default:
      return 'N/A';
  }
}
