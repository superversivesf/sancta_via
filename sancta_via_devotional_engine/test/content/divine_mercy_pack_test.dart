import 'package:sancta_via_devotional_engine/sancta_via_devotional_engine.dart';
import 'package:test/test.dart';

/// Fixture directory the content packs live in (tasks 14-16).
const String fixtureDir = 'test/fixtures/packs';

/// Loads the fixture pack with the given [id] (one devotion per pack).
ContentPack loadPack(String id) {
  final List<ContentPack> packs = PackLoader.loadFixturesIn(fixtureDir);
  return packs.firstWhere(
    (ContentPack pack) => pack.id == id,
    orElse: () => throw StateError(
      'test/fixtures/packs must contain a $id pack; '
      'loaded ids: ${packs.map((ContentPack p) => p.id).toList()}',
    ),
  );
}

/// The nine daily novena intentions (the classic widely-reproduced summary
/// list of St. Faustina's nine requests), indexed by novena day: day N means
/// the list's Nth item.
const List<String> nineDailyIntentions = <String>[
  'For all people, and for sinners above all: that the whole world may learn '
      'of your mercy and place its hope in it.',
  'For priests and religious: that, drawn up from the depths of your mercy, '
      'they may carry your pardon to every soul.',
  'For faithful and devout souls: that your mercy may walk beside them on '
      'every road of their life.',
  'For those who do not believe in God, and for those who do not yet know '
      'him: that the light of your mercy may dawn upon their hearts.',
  'For Christians who are separated from the Church: that the love of God may '
      'gather every straying sheep back into the one fold.',
  'For meek and humble souls, and for the souls of little children: that '
      'their innocence may call down the abundance of your mercy.',
  'For souls that honor your mercy: that, dwelling in the merciful Heart of '
      'Jesus, they may draw from it everything they need.',
  'For souls in purgatory: that your mercy may come to their relief in their '
      'trial, and open heaven to them in your appointed time.',
  'For souls grown lukewarm: that the fire of your mercy may awaken in them a '
      'perfect act of trust in Jesus.',
];

/// The chaplet's Divine-Mercy-specific formulas, attributed to the chaplet
/// tradition as universally reproduced (no Diary translations).
const List<String> chapletFormulaKeys = <String>[
  'dmn_blood_water',
  'dmn_eternal_father',
  'dmn_for_the_sake',
  'dmn_holy_god',
  'dmn_jesus_trust',
];

/// The traditional Roman prayers the chaplet interweaves (public domain).
const List<String> traditionalPrayerKeys = <String>[
  'dmn_our_father',
  'dmn_hail_mary',
  'dmn_apostles_creed',
  'dmn_glory_be',
];

void main() {
  group('divine mercy novena pack', () {
    test('loads from the fixtures directory', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      expect(pack.id, 'divine_mercy_novena');
      expect(pack.family, PackFamily.novena);
      expect(pack.title, isNotEmpty);
    });

    test('schedules the Easter-anchored nine-day window (-2, 9)', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      expect(pack.schedules, hasLength(1));
      expect(pack.schedule, same(pack.schedules.first));
      expect(pack.schedules.single, isA<EasterOffsetSpec>());
      final EasterOffsetSpec novena = pack.schedules.single as EasterOffsetSpec;
      expect(novena.startOffset, -2);
      expect(novena.lengthDays, 9);
    });

    test('resolves Good Friday 2026-04-03..2026-04-11 (9 dates), '
        'computus Easter Apr 5 2026', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      final ScheduleSpec novena = pack.schedule;

      // The computus pin: Easter is exactly 2026-04-05, so Good Friday is a
      // real Friday and the window starts two days before Easter.
      expect(easterSundayFor(2026), DateTime(2026, 4, 5));
      expect(DateTime(2026, 4, 3).weekday, DateTime.friday);

      // Day N of the novena falls on 2026-04-(2 + N): Good Friday .. Apr 11.
      for (int day = 3; day <= 11; day++) {
        final ScheduleResult result = novena.resolve(
          DateTime(2026, 4, day),
          const ScheduleContext(),
        );
        expect(result.due, isTrue, reason: '2026-04-$day must be due');
        expect(
          result.dayIndex,
          day - 2,
          reason: '2026-04-$day is day ${day - 2}',
        );
      }

      // Exactly the 9-day window: the days on either edge are not due, and
      // the whole month of April 2026 holds only those nine due dates.
      expect(
        novena.resolve(DateTime(2026, 4, 2), const ScheduleContext()).due,
        isFalse,
      );
      expect(
        novena.resolve(DateTime(2026, 4, 12), const ScheduleContext()).due,
        isFalse,
      );
      int dueCount = 0;
      for (int day = 1; day <= 30; day++) {
        if (novena
            .resolve(DateTime(2026, 4, day), const ScheduleContext())
            .due) {
          dueCount++;
        }
      }
      expect(dueCount, 9);
    });

    test('day-intention mapping returns intention list item N '
        '(pack.variants indexed by day)', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      expect(pack.variants, hasLength(9));

      // In-band mapping: each variant carries its own dayIndex, and the
      // nine indexes appear exactly 1..9, in order.
      for (int i = 0; i < pack.variants.length; i++) {
        expect(pack.variants[i]['dayIndex'], i + 1, reason: 'variants[$i]');
      }
      final Set<int> indexes = <int>{
        for (final Map<String, dynamic> variant in pack.variants)
          variant['dayIndex']! as int,
      };
      expect(indexes, <int>{1, 2, 3, 4, 5, 6, 7, 8, 9});

      for (int dayNumber = 1; dayNumber <= 9; dayNumber++) {
        // The session day index for 2026 walks from the schedule itself:
        // novena day N falls on April (2 + N), 2026.
        final ScheduleResult dayResult = pack.schedule.resolve(
          DateTime(2026, 4, 2 + dayNumber),
          const ScheduleContext(),
        );
        expect(
          dayResult.dayIndex,
          dayNumber,
          reason: 'day $dayNumber of the novena',
        );

        // The variant is found by its explicit dayIndex key, not list
        // position.
        final Map<String, dynamic> variant = pack.variants.singleWhere(
          (Map<String, dynamic> variant) => variant['dayIndex'] == dayNumber,
          orElse: () => throw StateError(
            'pack.variants must carry a day-$dayNumber variant',
          ),
        );
        expect(variant['id'], 'day-$dayNumber');
        expect(variant['title'], 'Day $dayNumber');
        expect(
          variant['intention'],
          nineDailyIntentions[dayNumber - 1],
          reason: 'day $dayNumber must carry intention item $dayNumber',
        );
        expect(
          variant['source'],
          'Chaplet novena tradition (St. Faustina request summaries)',
        );
        expect(variant['license'], 'public-domain summary');
      }
    });

    test('session: novena intention, opening prayers, Divine Mercy decades, '
        'Holy God x3, closing', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      final List<SessionStep> steps = pack.session.steps;
      expect(pack.session.id, 'divine-mercy-novena-session');
      expect(steps, hasLength(25));

      // The leading intercession step carries the '{{day}}' placeholder the
      // app layer substitutes with the pack's variant texts by session day
      // index (see Pack.variants and the report note). The token appears
      // exactly once.
      expect(steps[0], isA<IntercessionStep>());
      final IntercessionStep novenaIntention = steps[0] as IntercessionStep;
      expect(
        novenaIntention.prompt,
        "Offer today's novena intention for: {{day}} of the Divine Mercy "
        'Novena',
      );
      final String dayToken = '{{day}}';
      int dayTokenCount = 0;
      int position = novenaIntention.prompt.indexOf(dayToken);
      while (position >= 0) {
        dayTokenCount++;
        position = novenaIntention.prompt.indexOf(
          dayToken,
          position + dayToken.length,
        );
      }
      expect(dayTokenCount, 1);

      // Opening: the Sign of the Cross as a verse exchange...
      expect(steps[1], isA<VerseStep>());
      final VerseStep signOfTheCross = steps[1] as VerseStep;
      expect(
        signOfTheCross.versicle,
        'In the name of the Father, and of the Son, and of the Holy Spirit.',
      );
      expect(signOfTheCross.response, 'Amen.');

      // ...and the threefold 'O Blood and Water' invocation.
      expect(steps[2], isA<RepetitionStep>());
      final RepetitionStep bloodAndWater = steps[2] as RepetitionStep;
      expect(bloodAndWater.text.id, 'dmn_blood_water');
      expect(bloodAndWater.count, 3);

      // On the crucifix: Our Father; on the first three beads: three Hail
      // Marys as one prayer step per bead; then the Apostles' Creed.
      expect((steps[3] as PrayerStep).text.id, 'dmn_our_father');
      for (int i = 4; i <= 6; i++) {
        expect(steps[i], isA<PrayerStep>(), reason: 'steps[$i]');
        expect((steps[i] as PrayerStep).text.id, 'dmn_hail_mary');
      }
      expect((steps[7] as PrayerStep).text.id, 'dmn_apostles_creed');

      // Five decades, three steps each in order: Eternal Father (prayer),
      // 'For the sake of His sorrowful Passion' (repetition x10), Glory Be
      // (prayer). The Divine Mercy decade is NOT a Rosary BeadGroupStep.
      expect(steps.whereType<BeadGroupStep>(), isEmpty);
      for (int decade = 1; decade <= 5; decade++) {
        final int base = 8 + (decade - 1) * 3;
        expect(steps[base], isA<PrayerStep>(), reason: 'decade $decade');
        final PrayerStep eternalFather = steps[base] as PrayerStep;
        expect(eternalFather.id, 'dmn-decade-$decade-eternal-father');
        expect(eternalFather.text.id, 'dmn_eternal_father');

        expect(
          steps[base + 1],
          isA<RepetitionStep>(),
          reason: 'decade $decade',
        );
        final RepetitionStep forTheSake = steps[base + 1] as RepetitionStep;
        expect(forTheSake.id, 'dmn-decade-$decade-for-the-sake');
        expect(forTheSake.text.id, 'dmn_for_the_sake');
        expect(forTheSake.count, 10);

        expect(steps[base + 2], isA<PrayerStep>(), reason: 'decade $decade');
        final PrayerStep gloryBe = steps[base + 2] as PrayerStep;
        expect(gloryBe.id, 'dmn-decade-$decade-glory-be');
        expect(gloryBe.text.id, 'dmn_glory_be');
      }
      // The decades occupy exactly steps 8..22 of the session, in order.
      for (int i = 8; i <= 22; i++) {
        expect(
          steps[i],
          anyOf(isA<PrayerStep>(), isA<RepetitionStep>()),
          reason: 'steps[$i]',
        );
      }

      // Closing: the threefold Holy God antiphon, then 'Jesus, I trust in
      // You!'.
      expect(steps[23], isA<RepetitionStep>());
      final RepetitionStep holyGod = steps[23] as RepetitionStep;
      expect(holyGod.text.id, 'dmn_holy_god');
      expect(holyGod.count, 3);
      expect(steps[24], isA<PrayerStep>());
      expect((steps[24] as PrayerStep).text.id, 'dmn_jesus_trust');
    });

    test('every contentRef resolves into the content map', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      int referencedTexts = 0;
      for (final SessionStep step in pack.session.steps) {
        switch (step) {
          case PrayerStep(:final PrayerText text):
            expect(pack.content[text.id], text, reason: text.id);
            referencedTexts++;
          case RepetitionStep(:final PrayerText text):
            expect(pack.content[text.id], text, reason: text.id);
            referencedTexts++;
          case VerseStep():
            continue;
          case IntercessionStep():
            continue;
          default:
            fail('unexpected step type ${step.runtimeType}');
        }
      }
      // The 9 content entries are all reached by the session's refs: Our
      // Father, one Hail Mary text over three steps, each other formula.
      expect(referencedTexts, 23);
      expect(
        pack.content.keys,
        hasLength(chapletFormulaKeys.length + traditionalPrayerKeys.length),
      );
    });

    test('every text has source and license, and no Diary translations', () {
      final ContentPack pack = loadPack('divine_mercy_novena');
      for (final PrayerText entry in pack.content.values) {
        expect(entry.source, isNotEmpty, reason: entry.id);
        expect(entry.license, isNotEmpty, reason: entry.id);
      }

      // Chaplet formulas: chaplet-tradition attribution, public-domain gate.
      for (final String key in chapletFormulaKeys) {
        expect(
          pack.content[key]!.source,
          'Chaplet of the Divine Mercy tradition (reproduced e.g. by the '
          'USCCB)',
          reason: key,
        );
        expect(
          pack.content[key]!.license,
          'public-domain (universally reproduced; attribution: '
          'USCCB/MARIANS wording)',
          reason: key,
        );
      }

      // Traditional Roman prayers: repository-wide public-domain convention.
      for (final String key in traditionalPrayerKeys) {
        expect(
          pack.content[key]!.source,
          'Traditional Roman devotion',
          reason: key,
        );
        expect(pack.content[key]!.license, 'public-domain', reason: key);
      }

      // The core chaplet formulas verbatim.
      expect(
        pack.content['dmn_eternal_father']!.text,
        'Eternal Father, in union with the offering your Son made of himself '
        'upon the Cross, I bring before you the gift of his Body and Blood, '
        'his Soul and Divinity, given for the sins of the world and for our '
        'own. For the sake of that sacrifice, draw the whole world into your '
        'mercy.',
      );
      expect(
        pack.content['dmn_for_the_sake']!.text,
        'For His sorrowful Passion, Lord, pour out Your mercy on us and on '
        'the whole world.',
      );
      expect(
        pack.content['dmn_holy_god']!.text,
        'Holy God, Holy Mighty One, Holy Immortal One, have mercy on us and '
        'on the whole world.',
      );
      expect(pack.content['dmn_jesus_trust']!.text, 'Jesus, I trust in You!');
      expect(
        pack.content['dmn_blood_water']!.text,
        'O Blood and Water, which gushed forth from the Heart of Jesus as a '
        'fountain of mercy for us, I trust in You.',
      );

      // No Diary translation texts anywhere (content or variants): neither
      // the first-person novena translation formulas nor the Diary 1319
      // passage ('You expired, Jesus...' — 'source of life gushed forth') /
      // Diary 1763 wording ('unfathomable Divine Mercy') may reappear.
      final String allContent = <String>[
        for (final PrayerText entry in pack.content.values) entry.text,
        for (final Map<String, dynamic> variant in pack.variants)
          variant['intention']! as String,
      ].join('\n');
      const List<String> forbiddenDiaryPhrases = <String>[
        'Today bring to Me',
        'ocean of My mercy',
        'entreat My mercy',
        'source of life gushed forth',
        'unfathomable Divine Mercy',
      ];
      for (final String phrase in forbiddenDiaryPhrases) {
        expect(
          allContent,
          isNot(contains(phrase)),
          reason: 'forbidden: $phrase',
        );
      }
    });

    test('PackValidator passes for fixture year 2026', () {
      expect(
        PackValidator.problems(loadPack('divine_mercy_novena'), 2026),
        isEmpty,
      );
    });
  });
}
