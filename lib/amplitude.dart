import 'dart:async';

import 'package:flutter/services.dart';

import 'constants.dart';
import 'events/event_options.dart';
import 'events/identify_event.dart';
import 'events/identify.dart';
import 'events/revenue.dart';
import 'configuration.dart';
import 'events/base_event.dart';
import 'events/group_identify_event.dart';

class Amplitude {
  Configuration configuration;
  MethodChannel _channel = const MethodChannel('amplitude_flutter');
  String? _selfHostedUserId;
  String? _selfHostedDeviceId;
  int _identityRevision = 0;
  int _userIdentityRevision = 0;
  int _deviceIdentityRevision = 0;

  /// Whether the Amplitude instance has been successfully initialized
  ///
  /// ```
  /// var amplitude = Amplitude(Configuration(apiKey: 'apiKey'));
  /// // If care about init complete
  /// await amplitude.isBuilt;
  /// ```
  late Future<bool> isBuilt;

  /// Returns an Amplitude instance
  ///
  /// ```
  /// final amplitude = Amplitude(Configuration(apiKey: 'apiKey'));
  /// // If care about init complete
  /// await amplitude.isBuilt;
  /// ```
  Amplitude(this.configuration, [MethodChannel? methodChannel]) {
    if (configuration.serverUrl == null ||
        configuration.serverUrl!.trim().isEmpty) {
      throw ArgumentError.value(configuration.serverUrl, 'serverUrl',
          'A self-hosted ingestion endpoint is required');
    }
    _channel = methodChannel ?? _channel;
    _selfHostedUserId = configuration.userId;
    _selfHostedDeviceId = configuration.deviceId;
    isBuilt = _init();
  }

  /// Private method to initialize and return a `Future<bool>`
  Future<bool> _init() async {
    try {
      final userRevision = _userIdentityRevision;
      final deviceRevision = _deviceIdentityRevision;
      await _channel.invokeMethod('init', configuration.toMap());
      final instance = {'instanceName': configuration.instanceName};
      final userId = await _channel.invokeMethod<String?>(
        'getUserId',
        instance,
      );
      final deviceId = await _channel.invokeMethod<String?>(
        'getDeviceId',
        instance,
      );
      if (_userIdentityRevision == userRevision) {
        _selfHostedUserId = userId ?? _selfHostedUserId;
      }
      if (_deviceIdentityRevision == deviceRevision) {
        _selfHostedDeviceId = deviceId ?? _selfHostedDeviceId;
      }
      return true; // Initialization successful
    } catch (e) {
      print('Error initializing Amplitude: $e');
      return false; // Initialization failed
    }
  }

  /// Tracks an event. Events are saved locally.
  ///
  /// Uploads are batched to occur every 30 events or every 30 seconds
  /// (whichever comes first), as well as on app close.
  ///
  /// ```
  /// amplitude.track(BaseEvent('Button Clicked'))
  /// ```
  Future<void> track(BaseEvent event, [EventOptions? options]) async {
    if (options != null) {
      event.mergeEventOptions(options);
    }
    _applyIdentitySnapshot(event);

    return await _channel.invokeMethod('track', {
      'instanceName': configuration.instanceName,
      'event': event.toMap(),
    });
  }

  /// Updates user properties using operations provided via Identify API.
  ///
  /// Note that this will only affect only future events, and don't update historical events.
  ///
  /// To update user properties, first create an Identify object.
  ///
  /// Example: if you wanted to set a user's gender, increment their karma count by 1, you would do:
  /// ```
  /// final Identify identify = Identify()
  ///   ..set('gender','male')
  ///   ..add('karma', 1);
  /// amplitude.identify(identify);
  /// ```
  Future<void> identify(Identify identify, [EventOptions? options]) async {
    final event = IdentifyEvent();
    event.userProperties = identify.properties;

    if (options != null) {
      event.mergeEventOptions(options);
      if (options.userId != null) {
        // TODO(xinyi): make sure setUserId() is called on native platforms
        setUserId(options.userId!);
      }
      if (options.deviceId != null) {
        // TODO(xinyi): make sure setUserId() is called on native platforms
        setDeviceId(options.deviceId!);
      }
    }
    _applyIdentitySnapshot(event);

    return await _channel.invokeMethod('identify', {
      'instanceName': configuration.instanceName,
      'event': event.toMap(),
    });
  }

  /// Updates the properties of particular groups.
  ///
  /// This feature is available in accounts with a Growth or Enterprise plan
  /// with the [Accounts add-on](https://help.amplitude.com/hc/en-us/articles/115001765532-Account-level-reporting-in-Amplitude).
  ///
  /// Note that this will only affect future events, and don't update historical events.
  ///
  /// Accepts a [groupType], a [groupName], an [identify] object that's applied to the group,
  /// and an optional [eventOptions]
  ///
  /// Example: if you wanted to set a key-value pair as a group property to the enterprise group with group type to be plan, you would do:
  /// ```
  /// final groupIdentifyEvent = Identify()
  ///   ..set('key1', 'value1');
  /// amplitude.groupIdentify('plan', 'enterprise', identify);
  /// ```
  Future<void> groupIdentify(
    String groupType,
    String groupName,
    Identify identify, [
    EventOptions? options,
  ]) async {
    final event = GroupIdentifyEvent();
    final group = <String, dynamic>{};
    group[groupType] = groupName;
    event.groups = group;
    event.groupProperties = identify.properties;
    if (options != null) {
      event.mergeEventOptions(options);
    }
    _applyIdentitySnapshot(event);

    return await _channel.invokeMethod('groupIdentify', {
      'instanceName': configuration.instanceName,
      'event': event.toMap(),
    });
  }

  /// Adds a user to a group or groups. You need to specify a groupType and groupName(s).
  ///
  /// For example you can group people by their organization. In this case,
  /// groupType is 'orgId', and groupName would be the actual ID(s).
  /// groupName can be a string or an array of strings to indicate a user in multiple groups.
  ///
  /// ```
  /// amplitude.setGroup('orgId', '15');
  /// ```
  ///
  /// You can also call setGroup multiple times with different groupTypes to track
  /// multiple types of groups (up to 5 per app).
  /// Note: This will also set groupType: groupName as a user property.
  Future<void> setGroup(
    String groupType,
    dynamic groupName, [
    EventOptions? options,
  ]) async {
    if (groupName is! String && groupName is! List<String>) {
      // TODO(xinyi): log warn that groupName should be either a string or an array of string.
      return;
    }

    final identify = Identify().set(groupType, groupName);
    final event = IdentifyEvent()
      ..groups = {groupType: groupName}
      ..userProperties = identify.properties;

    if (options != null) {
      event.mergeEventOptions(options);
    }
    _applyIdentitySnapshot(event);

    return await _channel.invokeMethod('setGroup', {
      'instanceName': configuration.instanceName,
      'event': event.toMap(),
    });
  }

  /// Tracks revenue generated by a user.
  ///
  /// Example:
  /// ```
  /// final revenue = Revenue()
  ///   ..price = 3.99
  ///   ..quantity = 3
  ///   ..productId = 'com.company.productId';
  /// amplitude.revenue(revenue);
  /// ```
  Future<void> revenue(Revenue revenue, [EventOptions? options]) async {
    if (!revenue.isValid()) {
      // TODO(xinyi): logger.warn('Invalid revenue object, missing required fields')
      return;
    }
    final event = revenue.toRevenueEvent();
    if (options != null) {
      event.mergeEventOptions(options);
    }
    _applyIdentitySnapshot(event);

    return await _channel.invokeMethod('revenue', {
      'instanceName': configuration.instanceName,
      'event': event.toMap(),
    });
  }

  /// Get the current user Id.
  /// ```
  /// final userId = await amplitude.getUserId();
  /// ```
  Future<String?> getUserId() async {
    final revision = _userIdentityRevision;
    final userId = await _channel.invokeMethod<String?>('getUserId', {
      'instanceName': configuration.instanceName,
    });
    if (_userIdentityRevision == revision) {
      _selfHostedUserId = userId;
    }
    return userId;
  }

  /// Set a custom user Id.
  ///
  /// If your app has its own login system that you want to track users with,
  /// you can set the userId.
  ///
  /// ```
  /// amplitude.setUserId('user Id');
  /// ```
  Future<void> setUserId(String? userId) async {
    final previousUserId = _selfHostedUserId;
    _identityRevision++;
    final revision = ++_userIdentityRevision;
    _selfHostedUserId = userId;
    Map<String, String?> properties = {};
    properties['setUserId'] = userId;

    try {
      await _channel.invokeMethod('setUserId', {
        'instanceName': configuration.instanceName,
        'properties': properties,
      });
    } catch (_) {
      if (_userIdentityRevision == revision) {
        _selfHostedUserId = previousUserId;
      }
      rethrow;
    }
  }

  /// Get the current device ID.
  ///
  /// ```
  /// final deviceId = await amplitude.getDeviceId();
  /// ```
  Future<String?> getDeviceId() async {
    final revision = _deviceIdentityRevision;
    final deviceId = await _channel.invokeMethod<String?>('getDeviceId', {
      'instanceName': configuration.instanceName,
    });
    if (_deviceIdentityRevision == revision) {
      _selfHostedDeviceId = deviceId;
    }
    return deviceId;
  }

  /// Sets a custom device ID.
  ///
  /// Make sure the value is sufficiently unique. Amplitude recommends using a UUID.
  ///
  /// ```
  /// amplitude.setDeviceId('device Id');
  /// ```
  Future<void> setDeviceId(String? deviceId) async {
    final previousDeviceId = _selfHostedDeviceId;
    _identityRevision++;
    final revision = ++_deviceIdentityRevision;
    _selfHostedDeviceId = deviceId;
    Map<String, String?> properties = {};
    properties['setDeviceId'] = deviceId;

    try {
      await _channel.invokeMethod('setDeviceId', {
        'instanceName': configuration.instanceName,
        'properties': properties,
      });
    } catch (_) {
      if (_deviceIdentityRevision == revision) {
        _selfHostedDeviceId = previousDeviceId;
      }
      rethrow;
    }
  }

  /// Get the current session ID.
  ///
  /// ```
  /// final sessionId = await amplitude.getSessionId();
  /// ```
  Future<int?> getSessionId() async {
    return await _channel.invokeMethod('getSessionId', {
      'instanceName': configuration.instanceName,
    });
  }

  /// Disables tracking.
  ///
  /// Set setOptOut to true to disable logging for a specific user.
  /// Set setOptOut to false to re-enable logging.
  Future<void> setOptOut(bool enabled) async {
    Map<String, bool> properties = {};
    properties['setOptOut'] = enabled;

    return await _channel.invokeMethod('setOptOut', {
      'instanceName': configuration.instanceName,
      'properties': properties,
    });
  }

  /// Resets userId to 'null' and deviceId to a random UUID.
  ///
  /// Note different devices on different platforms should have different device Ids.
  Future<void> reset() async {
    final previousUserId = _selfHostedUserId;
    final previousDeviceId = _selfHostedDeviceId;
    _identityRevision++;
    final userRevision = ++_userIdentityRevision;
    final deviceRevision = ++_deviceIdentityRevision;
    _selfHostedUserId = null;
    _selfHostedDeviceId = null;

    try {
      await _channel.invokeMethod('reset', {
        'instanceName': configuration.instanceName,
      });
    } catch (_) {
      if (_userIdentityRevision == userRevision) {
        _selfHostedUserId = previousUserId;
      }
      if (_deviceIdentityRevision == deviceRevision) {
        _selfHostedDeviceId = previousDeviceId;
      }
      rethrow;
    }

    final deviceId = await _channel.invokeMethod<String?>('getDeviceId', {
      'instanceName': configuration.instanceName,
    });
    if (_deviceIdentityRevision == deviceRevision) {
      _selfHostedDeviceId = deviceId;
    }
  }

  /// Flush events in storage.
  Future<void> flush() async {
    return await _channel.invokeMethod('flush', {
      'instanceName': configuration.instanceName,
    });
  }

  void _applyIdentitySnapshot(BaseEvent event) {
    event.userId ??= _selfHostedUserId;
    event.deviceId ??= _selfHostedDeviceId;

    // Native identity updates are asynchronous. A reset can otherwise rewrite
    // the identity of events that were already queued on Android. Preserve the
    // event-time identity in a reserved property for self-hosted ingestion.
    if (_identityRevision > 0) {
      final effectiveUserId = event.userId;
      final effectiveDeviceId = event.deviceId;
      event.eventProperties ??= <String, dynamic>{};
      event.eventProperties![Constants.selfHostedIdentityEventProperty] = {
        'state': effectiveUserId == null ? 'anonymous' : 'identified',
        if (effectiveUserId != null) 'user_id': effectiveUserId,
        if (effectiveDeviceId != null) 'device_id': effectiveDeviceId,
        'revision': _identityRevision,
      };
    }
  }
}
