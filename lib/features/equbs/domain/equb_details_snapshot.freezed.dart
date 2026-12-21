// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'equb_details_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EqubDetailsSnapshot {

 String get accountId; EqubGroup get equb; CyclePeriod? get round; List<EqubRosterEntry> get roster; DateTime get cachedAt;
/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EqubDetailsSnapshotCopyWith<EqubDetailsSnapshot> get copyWith => _$EqubDetailsSnapshotCopyWithImpl<EqubDetailsSnapshot>(this as EqubDetailsSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EqubDetailsSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EqubDetailsSnapshot&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.equb, _this.equb) || other.equb == _this.equb)&&(identical(other.round, _this.round) || other.round == _this.round)&&const DeepCollectionEquality().equals(other.roster, _this.roster)&&(identical(other.cachedAt, _this.cachedAt) || other.cachedAt == _this.cachedAt));
}


@override
int get hashCode {
  final _this = this as EqubDetailsSnapshot;
  return Object.hash(runtimeType,_this.accountId,_this.equb,_this.round,const DeepCollectionEquality().hash(_this.roster),_this.cachedAt);
}

@override
String toString() {
  final _this = this as EqubDetailsSnapshot;
  return 'EqubDetailsSnapshot(accountId: ${_this.accountId}, equb: ${_this.equb}, round: ${_this.round}, roster: ${_this.roster}, cachedAt: ${_this.cachedAt})';
}


}

/// @nodoc
abstract mixin class $EqubDetailsSnapshotCopyWith<$Res>  {
  factory $EqubDetailsSnapshotCopyWith(EqubDetailsSnapshot value, $Res Function(EqubDetailsSnapshot) _then) = _$EqubDetailsSnapshotCopyWithImpl;
@useResult
$Res call({
 String accountId, EqubGroup equb, CyclePeriod? round, List<EqubRosterEntry> roster, DateTime cachedAt
});


$EqubGroupCopyWith<$Res> get equb;$CyclePeriodCopyWith<$Res>? get round;

}
/// @nodoc
class _$EqubDetailsSnapshotCopyWithImpl<$Res>
    implements $EqubDetailsSnapshotCopyWith<$Res> {
  _$EqubDetailsSnapshotCopyWithImpl(this._self, this._then);

  final EqubDetailsSnapshot _self;
  final $Res Function(EqubDetailsSnapshot) _then;

/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = null,Object? equb = null,Object? round = freezed,Object? roster = null,Object? cachedAt = null,}) {
  return _then(EqubDetailsSnapshot(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,equb: null == equb ? _self.equb : equb // ignore: cast_nullable_to_non_nullable
as EqubGroup,round: freezed == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as CyclePeriod?,roster: null == roster ? _self.roster : roster // ignore: cast_nullable_to_non_nullable
as List<EqubRosterEntry>,cachedAt: null == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EqubGroupCopyWith<$Res> get equb {
  
  return $EqubGroupCopyWith<$Res>(_self.equb, (value) {
    return _then(_self.copyWith(equb: value));
  });
}/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CyclePeriodCopyWith<$Res>? get round {
    if (_self.round == null) {
    return null;
  }

  return $CyclePeriodCopyWith<$Res>(_self.round!, (value) {
    return _then(_self.copyWith(round: value));
  });
}
}


/// Adds pattern-matching-related methods to [EqubDetailsSnapshot].
extension EqubDetailsSnapshotPatterns on EqubDetailsSnapshot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EqubDetailsSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EqubDetailsSnapshot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EqubDetailsSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _EqubDetailsSnapshot():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EqubDetailsSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _EqubDetailsSnapshot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accountId,  EqubGroup equb,  CyclePeriod? round,  List<EqubRosterEntry> roster,  DateTime cachedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EqubDetailsSnapshot() when $default != null:
return $default(_that.accountId,_that.equb,_that.round,_that.roster,_that.cachedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accountId,  EqubGroup equb,  CyclePeriod? round,  List<EqubRosterEntry> roster,  DateTime cachedAt)  $default,) {final _that = this;
switch (_that) {
case _EqubDetailsSnapshot():
return $default(_that.accountId,_that.equb,_that.round,_that.roster,_that.cachedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accountId,  EqubGroup equb,  CyclePeriod? round,  List<EqubRosterEntry> roster,  DateTime cachedAt)?  $default,) {final _that = this;
switch (_that) {
case _EqubDetailsSnapshot() when $default != null:
return $default(_that.accountId,_that.equb,_that.round,_that.roster,_that.cachedAt);case _:
  return null;

}
}

}

/// @nodoc


class _EqubDetailsSnapshot implements EqubDetailsSnapshot {
  const _EqubDetailsSnapshot({required this.accountId, required this.equb, this.round, required  List<EqubRosterEntry> roster, required this.cachedAt}): _roster = roster;
  

@override final  String accountId;
@override final  EqubGroup equb;
@override final  CyclePeriod? round;
 final  List<EqubRosterEntry> _roster;
@override List<EqubRosterEntry> get roster {
  if (_roster is EqualUnmodifiableListView) return _roster;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_roster);
}

@override final  DateTime cachedAt;

/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EqubDetailsSnapshotCopyWith<_EqubDetailsSnapshot> get copyWith => __$EqubDetailsSnapshotCopyWithImpl<_EqubDetailsSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EqubDetailsSnapshot&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.equb, equb) || other.equb == equb)&&(identical(other.round, round) || other.round == round)&&const DeepCollectionEquality().equals(other.roster, _roster)&&(identical(other.cachedAt, cachedAt) || other.cachedAt == cachedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accountId,equb,round,const DeepCollectionEquality().hash(_roster),cachedAt);
}

@override
String toString() {
    return 'EqubDetailsSnapshot(accountId: $accountId, equb: $equb, round: $round, roster: $roster, cachedAt: $cachedAt)';
}


}

/// @nodoc
abstract mixin class _$EqubDetailsSnapshotCopyWith<$Res> implements $EqubDetailsSnapshotCopyWith<$Res> {
  factory _$EqubDetailsSnapshotCopyWith(_EqubDetailsSnapshot value, $Res Function(_EqubDetailsSnapshot) _then) = __$EqubDetailsSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String accountId, EqubGroup equb, CyclePeriod? round, List<EqubRosterEntry> roster, DateTime cachedAt
});


@override $EqubGroupCopyWith<$Res> get equb;@override $CyclePeriodCopyWith<$Res>? get round;

}
/// @nodoc
class __$EqubDetailsSnapshotCopyWithImpl<$Res>
    implements _$EqubDetailsSnapshotCopyWith<$Res> {
  __$EqubDetailsSnapshotCopyWithImpl(this._self, this._then);

  final _EqubDetailsSnapshot _self;
  final $Res Function(_EqubDetailsSnapshot) _then;

/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = null,Object? equb = null,Object? round = freezed,Object? roster = null,Object? cachedAt = null,}) {
  return _then(_EqubDetailsSnapshot(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,equb: null == equb ? _self.equb : equb // ignore: cast_nullable_to_non_nullable
as EqubGroup,round: freezed == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as CyclePeriod?,roster: null == roster ? _self._roster : roster // ignore: cast_nullable_to_non_nullable
as List<EqubRosterEntry>,cachedAt: null == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EqubGroupCopyWith<$Res> get equb {
  
  return $EqubGroupCopyWith<$Res>(_self.equb, (value) {
    return _then(_self.copyWith(equb: value));
  });
}/// Create a copy of EqubDetailsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CyclePeriodCopyWith<$Res>? get round {
    if (_self.round == null) {
    return null;
  }

  return $CyclePeriodCopyWith<$Res>(_self.round!, (value) {
    return _then(_self.copyWith(round: value));
  });
}
}

// dart format on
