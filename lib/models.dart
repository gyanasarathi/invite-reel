import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Occasions shown as filter chips on the home screen.
enum Occasion {
  wedding('Wedding'),
  birthday('Birthday'),
  festival('Festival'),
  housewarming('Housewarming'),
  anniversary('Anniversary'),
  baby('Baby');

  const Occasion(this.label);
  final String label;
}

/// Animated background effects. All are drawn procedurally on-device.
enum Effect { petals, confetti, sparkles, diyas, hearts, balloons, bokeh, stars }

/// Decorative frame drawn around the invite.
enum Ornament { goldBorder, floralCorners, toran, none }

/// Shape the photos are framed in.
enum PhotoFrame { circle, arch, roundedRect }

class InvitePalette {
  const InvitePalette({
    required this.background,
    required this.text,
    required this.accent,
    required this.muted,
    this.effectColors = const [],
  });

  /// Top-to-bottom background gradient.
  final List<Color> background;
  final Color text;
  final Color accent;
  final Color muted;
  final List<Color> effectColors;
}

class InviteTemplate {
  const InviteTemplate({
    required this.id,
    required this.name,
    required this.occasion,
    required this.palette,
    required this.effects,
    required this.ornament,
    required this.photoFrame,
    required this.titleFont,
    required this.headingFont,
    required this.bodyFont,
    required this.defaults,
    required this.titleLabel,
    required this.music,
    this.premium = false,
    this.mandala = false,
  });

  final String id;
  final String name;
  final Occasion occasion;
  final InvitePalette palette;
  final List<Effect> effects;
  final Ornament ornament;
  final PhotoFrame photoFrame;
  final String titleFont;
  final String headingFont;
  final String bodyFont;
  final bool premium;
  final bool mandala;

  /// Label for the main name field, e.g. "Couple names".
  final String titleLabel;

  /// Default asset path of the background music.
  final String music;

  /// Sample values the editor starts with.
  final InviteData defaults;
}

class InviteData {
  InviteData({
    required this.headline,
    required this.title,
    required this.subtitle,
    required this.dateText,
    required this.timeText,
    required this.venue,
    required this.address,
    required this.closing,
    required this.hosts,
    this.contact = '',
  });

  String headline;
  String title;
  String subtitle;
  String dateText;
  String timeText;
  String venue;
  String address;
  String closing;
  String hosts;
  String contact;

  InviteData copy() => InviteData(
        headline: headline,
        title: title,
        subtitle: subtitle,
        dateText: dateText,
        timeText: timeText,
        venue: venue,
        address: address,
        closing: closing,
        hosts: hosts,
        contact: contact,
      );
}

/// Everything the renderer needs to draw one invite.
class RenderInput {
  RenderInput({
    required this.template,
    required this.data,
    this.photos = const [],
    this.watermark = true,
  });

  final InviteTemplate template;
  final InviteData data;
  final List<ui.Image> photos;
  final bool watermark;
}

/// Music choice: either a bundled asset or a file the user picked.
class MusicChoice {
  const MusicChoice.asset(this.path, this.label) : isAsset = true;
  const MusicChoice.file(this.path, this.label) : isAsset = false;
  const MusicChoice.none()
      : path = '',
        label = 'No music',
        isAsset = false;

  final String path;
  final String label;
  final bool isAsset;
  bool get isNone => path.isEmpty;
}

const bundledMusic = [
  MusicChoice.asset('assets/music/gentle_piano.m4a', 'Gentle piano'),
  MusicChoice.asset('assets/music/festive_bells.m4a', 'Festive bells'),
  MusicChoice.asset('assets/music/happy_pluck.m4a', 'Happy pluck'),
];
