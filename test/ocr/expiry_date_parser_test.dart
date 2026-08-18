import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';

void main() {
  const parser = ExpiryDateParser();
  final now = DateTime(2026, 8, 13);

  group('numeric dd/MM/yyyy and variants', () {
    test('dd/MM/yyyy resolves to the exact day', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('dd-MM-yy with dash separators and 2-digit year', () {
      final result = parser.parse('25-03-26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('dd.MM.yyyy with dot separators', () {
      final result = parser.parse('25.03.2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('unambiguous day-first when first field > 12', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('MM/dd inferred when second field > 12 and first <= 12', () {
      // 03/25/2026: 25 cannot be a month, so it must be the day even though
      // it appears second.
      final result = parser.parse('03/25/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('genuinely ambiguous dd/MM defaults to day-first', () {
      // Both fields <= 12: 03/04/2026 is read as 3 April, not 4 March.
      final result = parser.parse('03/04/2026', now: now);
      expect(result?.date, DateTime(2026, 4, 3));
    });

    test('invalid day/month combination (both > 12) is not a candidate', () {
      final result = parser.parse('13/13/2026', now: now);
      expect(result, isNull);
    });

    test('overflowing day for the month is rejected, not rolled over', () {
      // 31/02 is not a valid date; DateTime would silently roll it to March.
      final result = parser.parse('31/02/2026', now: now);
      expect(result, isNull);
    });
  });

  group('MM/yyyy (no day)', () {
    test('MM/yyyy resolves to the last day of the month', () {
      final result = parser.parse('05/2026', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('MM-yy with 2-digit year', () {
      final result = parser.parse('05-26', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
    });

    test('MM.yyyy with dot separator', () {
      final result = parser.parse('02.2027', now: now);
      // February 2027 is not a leap year -> last day is 28.
      expect(result?.date, DateTime(2027, 2, 28));
    });

    test('does not double-count the tail of a dd/MM/yyyy match', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.granularity, ExpiryDateGranularity.day);
    });
  });

  group('month spelled out in words', () {
    test('English abbreviated month with day', () {
      final result = parser.parse('25 MAR 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('English full month with day', () {
      final result = parser.parse('25 March 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Italian abbreviated month with day', () {
      final result = parser.parse('25 GEN 2026', now: now);
      expect(result?.date, DateTime(2026, 1, 25));
    });

    test('Italian full month with day', () {
      final result = parser.parse('25 gennaio 2026', now: now);
      expect(result?.date, DateTime(2026, 1, 25));
    });

    test('English MAY vs Italian MAG both resolve to May', () {
      expect(
        parser.parse('10 MAY 2026', now: now)?.date,
        DateTime(2026, 5, 10),
      );
      expect(
        parser.parse('10 MAG 2026', now: now)?.date,
        DateTime(2026, 5, 10),
      );
    });

    test('English OCT vs Italian OTT both resolve to October', () {
      expect(
        parser.parse('10 OCT 2026', now: now)?.date,
        DateTime(2026, 10, 10),
      );
      expect(
        parser.parse('10 OTT 2026', now: now)?.date,
        DateTime(2026, 10, 10),
      );
    });

    test('English DEC vs Italian DIC both resolve to December', () {
      expect(
        parser.parse('10 DEC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
      expect(
        parser.parse('10 DIC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
    });

    test('month name is case-insensitive', () {
      expect(
        parser.parse('10 dec 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
      expect(
        parser.parse('10 DeC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
    });

    test('word month without a day resolves to end of month', () {
      final result = parser.parse('MAR 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('word month with 2-digit year', () {
      final result = parser.parse('25 MAR 26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('unrecognized word is not treated as a month', () {
      final result = parser.parse('BATCH 2026', now: now);
      expect(result, isNull);
    });
  });

  group('prefixes', () {
    test('EXP prefix', () {
      final result = parser.parse('EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('EXP. with dot', () {
      final result = parser.parse('EXP.: 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Scad. (Italian) prefix', () {
      final result = parser.parse('Scad.: 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('BBD prefix', () {
      final result = parser.parse('BBD 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Best before prefix', () {
      final result = parser.parse('Best before 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('TMC prefix', () {
      final result = parser.parse('TMC 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Da consumarsi preferibilmente entro (Italian) prefix', () {
      final result = parser.parse(
        'Da consumarsi preferibilmente entro 25/03/2026',
        now: now,
      );
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('prefix separated from the date by a line break still matches', () {
      final result = parser.parse('EXP\n25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('two-digit year century resolution', () {
    test('yy resolves to 20yy for a near-future year', () {
      final result = parser.parse('01/01/26', now: now);
      expect(result?.date.year, 2026);
    });

    test('yy resolves to 20yy at the boundary of the future window', () {
      // now = 2026-08-13, max future window is 15 years -> 2041. yy=41 is
      // exactly at the edge and should resolve to 2041, not 1941.
      final result = parser.parse('01/01/41', now: now);
      expect(result?.date.year, 2041);
    });

    test('a year already in the past few years still resolves within the '
        'current century', () {
      // now = 2026-08-13; 01/09/24 (1 Sep 2024) is within the plausibility
      // window (-2 years) so it is not discarded, unlike a January date that
      // would fall outside it.
      final result = parser.parse('01/09/24', now: now);
      expect(result?.date.year, 2024);
    });
  });

  group('lot numbers are not read as dates', () {
    test('a lot number line yields no date candidate', () {
      final result = parser.parse('L2450123456', now: now);
      expect(result, isNull);
    });

    test('a lot number alongside a real date only yields the real date', () {
      final result = parser.parse('L2450123456 EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('multiple dates', () {
    test('a prefixed expiry date wins over an unprefixed production date', () {
      final result = parser.parse('01/01/2026\nEXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('when several candidates share prefix status, the furthest in the '
        'future wins', () {
      final result = parser.parse('01/01/2026 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('production date before an EXP-prefixed date is not chosen even '
        'though the EXP date happens to come first in the text', () {
      final result = parser.parse('EXP 25/03/2026 PROD 01/01/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('implausible dates are discarded', () {
    test('a date far in the past (OCR misread) is discarded', () {
      final result = parser.parse('25/03/1990', now: now);
      expect(result, isNull);
    });

    test('a date far in the future is discarded', () {
      final result = parser.parse('25/03/2099', now: now);
      expect(result, isNull);
    });

    test('an implausible candidate does not suppress a plausible one found '
        'alongside it', () {
      final result = parser.parse('25/03/1990 EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('noisy OCR text', () {
    test('O/Q are folded to 0 within a numeric run', () {
      // "O5/2O26" ~ "05/2026" after an OCR misread of 0 as O.
      final result = parser.parse('O5/2O26', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
    });

    test('I/l are folded to 1 within a numeric run', () {
      final result = parser.parse('25/03/2O26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('spelled-out month names are not corrupted by the OCR-confusion '
        'fold', () {
      final result = parser.parse('25 OTT 2026', now: now);
      expect(result?.date, DateTime(2026, 10, 25));
    });

    test('multiple lines and extra whitespace do not break matching', () {
      final result = parser.parse('\n\n  EXP   25/03/2026  \n\n', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('no date found', () {
    test('empty text yields null', () {
      expect(parser.parse('', now: now), isNull);
    });

    test('text with no date-like content yields null', () {
      expect(
        parser.parse('Ingredients: milk, sugar, cocoa.', now: now),
        isNull,
      );
    });

    test('never throws on garbage input', () {
      expect(() => parser.parse('////....----', now: now), returnsNormally);
      expect(parser.parse('////....----', now: now), isNull);
    });
  });

  // ==========================================================================
  // T3 - Forme e distrattori REALI del corpus di riferimento (test/ocr/).
  //
  // Ogni test di questo blocco cita il file della foto da cui proviene la
  // stringa, cosi' che il legame fra il test e l'evidenza misurata resti
  // verificabile. Il testo usato e' quello GREZZO letto da ML Kit sul
  // Pixel 8a, non la stringa "pulita" stampata sulla confezione.
  //
  // `now` e' fissato al 2026-08-18 (data di cattura del corpus) come nel
  // banco di prova `integration_test/expiry_ocr_corpus_test.dart`.
  // ==========================================================================
  group('T3 corpus: forme non coperte dal parser originale', () {
    final corpusNow = DateTime(2026, 8, 18);

    test('ddmmyyyy compatto senza separatori (102819331 "24022027")', () {
      final result = parser.parse('24022027', now: corpusNow);
      expect(result?.date, DateTime(2027, 2, 24));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('dd mm yyyy separato da spazi (103012701 "13 10 2026")', () {
      final result = parser.parse('13 10 2026', now: corpusNow);
      expect(result?.date, DateTime(2026, 10, 13));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('ddmmyy compatto senza separatori (102804669, stampato "140627")', () {
      final result = parser.parse('140627', now: corpusNow);
      expect(result?.date, DateTime(2027, 6, 14));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('"A40627": la lettura errata di ML Kit resta senza data, perche' "'"
        ' ricostruirla richiederebbe inventare una cifra', () {
      // Su 102804669 ML Kit legge "A40627" invece di "140627": ha reso "14"
      // come "A4". Nessun folding carattere-per-carattere puo' recuperarlo
      // ("A"->"4" darebbe "440627", cioe' il giorno 44, comunque invalido);
      // servirebbe indovinare che "A4" stia per "14", cioe' inventare una
      // cifra che l'OCR non ha letto. Vietato da ADR-07: meglio null.
      expect(parser.parse('A40627', now: corpusNow), isNull);
      // Anche con il folding A->4 ipotizzato, il risultato resta null.
      expect(parser.parse('440627', now: corpusNow), isNull);
    });

    test('mm.yyyy parziale (103517622 "03.2026") -> fine mese', () {
      final result = parser.parse('03.2026', now: corpusNow);
      expect(result?.date, DateTime(2026, 3, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('mm.yyyy resta corretto anche accanto al lotto della stessa foto', () {
      // 103517622 porta il lotto "086.12.4", nello stesso stile grafico
      // della data: non deve produrre un candidato concorrente.
      final result = parser.parse(
        '11693 086.12.4 17 PP 03.2026',
        now: corpusNow,
      );
      expect(result?.date, DateTime(2026, 3, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('dd/MM/yy con anno a 2 cifre (102954649 "15/10/26")', () {
      final result = parser.parse('15/10/26', now: corpusNow);
      expect(result?.date, DateTime(2026, 10, 15));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('O iniziale foldata a 0 anche se isolata dai punti '
        '(103002327 "O5.09.2026")', () {
      final result = parser.parse('O5.09.2026', now: corpusNow);
      expect(result?.date, DateTime(2026, 9, 5));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('data con orario concatenato dall\'OCR '
        '(102842575 roi "31/07202617:4")', () {
      final result = parser.parse('31/07202617:4', now: corpusNow);
      expect(result?.date, DateTime(2026, 7, 31));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });
  });

  group('T3 corpus: i distrattori reali non producono la data sbagliata', () {
    final corpusNow = DateTime(2026, 8, 18);

    test('lotto "260717F2" sopra la data non diventa un candidato '
        '(102954649)', () {
      // E' il rischio di falso positivo peggiore del corpus: letto come
      // ddmmyy darebbe 17/07/2026, plausibilissimo. Sopravvive solo perche'
      // il run di 6 cifre e' il PREFISSO di un token piu' lungo, quindi il
      // vincolo \b lo esclude; e comunque l'anno "17" -> 2017 cadrebbe fuori
      // dalla finestra di plausibilita'.
      expect(parser.parse('260717F2', now: corpusNow), isNull);
      expect(parser.parse('250717F2', now: corpusNow), isNull);
      // E con la data vera accanto, vince la data vera.
      expect(
        parser.parse('260717F2 15/10/26', now: corpusNow)?.date,
        DateTime(2026, 10, 15),
      );
      expect(
        parser
            .parse(
              'CONF. IN ATP IT 06 106 CE 260717F2 15/10/26',
              now: corpusNow,
            )
            ?.date,
        DateTime(2026, 10, 15),
      );
    });

    test('lotto "26052100" a 8 cifre e\' escluso dalla FINESTRA sull\'anno, '
        'non dalla lunghezza', () {
      // Argomento importante: "24022027" dimostra che una data vera puo'
      // avere 8 cifre, quindi la lunghezza non discrimina piu'. Qui l'anno
      // risultante e' "00" -> 2000, fuori finestra.
      expect(parser.parse('26052100', now: corpusNow), isNull);
    });

    test('lotto "26/41353" non produce una data (102903258)', () {
      expect(parser.parse('26/41353', now: corpusNow), isNull);
    });

    test('data di produzione con prefisso PROD non vince sulla scadenza '
        '(102842575)', () {
      final result = parser.parse(
        'PROD: 05/06/2025 SCAD. 31/07/2026',
        now: corpusNow,
      );
      expect(result?.date, DateTime(2026, 7, 31));
    });

    test('una data di PRODUZIONE da sola non viene restituita', () {
      // Preferire null a una data che sappiamo essere del tipo sbagliato.
      expect(parser.parse('PROD: 05/06/2025', now: corpusNow), isNull);
      expect(
        parser.parse('Data di produzione: 01/01/2026', now: corpusNow),
        isNull,
      );
    });

    test('produzione integra + scadenza TRONCATA dall\'OCR -> null, non la '
        'produzione (103459070)', () {
      // Il caso che la regola "la data piu' futura vince" sbagliava: la
      // scadenza "Exp28/02/202" ha l'anno tagliato e non e' un candidato,
      // percio' senza il prefisso negativo avrebbe vinto la produzione.
      expect(
        parser.parse('Prod 27/01/2029 Exp28/02/202', now: corpusNow),
        isNull,
      );
    });

    test('produzione + scadenza entrambe leggibili -> vince la scadenza '
        '(103459070)', () {
      final result = parser.parse(
        'Prod 27/01/2026 EXP 28/02/2027 L6027 A 01:08',
        now: corpusNow,
      );
      expect(result?.date, DateTime(2027, 2, 28));
    });

    test('tre date concorrenti: vince quella dopo il prefisso italiano lungo '
        '(103400370)', () {
      final result = parser.parse(
        'Data di produzione: 01/01/2026 '
        'Da consumarsi preferibilmente entro il: 30/09/2026',
        now: corpusNow,
      );
      expect(result?.date, DateTime(2026, 9, 30));
    });

    test('rumore OCR "47/012028 ..." non produce alcuna data (102811407)', () {
      // "012028" e' un run di 6 cifre delimitato: senza il divieto di
      // scambio giorno/mese sulle forme compatte diventerebbe 20/01/2028,
      // una data che sulla confezione non esiste.
      expect(
        parser.parse('47/012028 IMRDOPBGSVD25O RO3 03.2', now: corpusNow),
        isNull,
      );
      expect(parser.parse('012028', now: corpusNow), isNull);
    });

    test('gli orari stampati accanto alla data non diventano date', () {
      expect(parser.parse('17:45', now: corpusNow), isNull);
      expect(parser.parse('08:46:12', now: corpusNow), isNull);
      expect(parser.parse('31 J HLY 11:43:00', now: corpusNow), isNull);
    });

    test('i codici a barre e i lotti alfanumerici del corpus restano senza '
        'data', () {
      const lots = <String>[
        '5711070903317',
        '8001665126618',
        'SC11135058200367',
        '01A02187',
        '04026',
        '526101',
        'L0303',
        '086.12.4',
        '6182.L37.3.15',
        'L260198/770',
        'L0C119615',
        'L.25217',
        '.F26056B',
        '3103 5091',
        'IT00447UD',
        '2026-01-01',
      ];
      for (final lot in lots) {
        expect(
          parser.parse(lot, now: corpusNow),
          isNull,
          reason: 'il lotto/codice "$lot" non deve produrre una data',
        );
      }
    });

    test('una terna di numeri piccoli separati da spazi non e\' una data', () {
      // Motiva l'anno a 4 cifre obbligatorio nella forma separata da spazi:
      // con "yy" ammesso, "L 1 2 26" diventerebbe il 1 febbraio 2026.
      expect(parser.parse('L 1 2 26', now: corpusNow), isNull);
      expect(parser.parse('IT 06 106 CE', now: corpusNow), isNull);
    });
  });

  group('T3: precedenza fra le forme compatte e quelle separate', () {
    final corpusNow = DateTime(2026, 8, 18);

    test('una data con separatori batte un ddmmyy compatto concorrente', () {
      // Il compatto a 2 cifre e' l'ultima risorsa: non deve mai scavalcare
      // una data scritta con separatori, nemmeno se e' piu' futura.
      final result = parser.parse('15/10/26 310127', now: corpusNow);
      expect(result?.date, DateTime(2026, 10, 15));
    });

    test('il ddmmyy compatto viene usato se e\' l\'unico candidato', () {
      final result = parser.parse('140627', now: corpusNow);
      expect(result?.date, DateTime(2027, 6, 14));
    });

    test('il ddmmyyyy compatto concorre alla pari e la data piu\' futura '
        'vince', () {
      final result = parser.parse('24022027 01/01/2026', now: corpusNow);
      expect(result?.date, DateTime(2027, 2, 24));
    });

    test('nessuno scambio giorno/mese sulle forme compatte', () {
      // "01202028" con scambio darebbe il 20 gennaio 2028; senza, il mese 20
      // e' invalido e il token viene scartato.
      expect(parser.parse('01202028', now: corpusNow), isNull);
      // Con i separatori lo scambio resta attivo (forma US esplicita).
      expect(
        parser.parse('01/20/2028', now: corpusNow)?.date,
        DateTime(2028, 1, 20),
      );
    });
  });

  group('T3: casi limite delle nuove forme', () {
    final corpusNow = DateTime(2026, 8, 18);

    test('la stessa data ripetuta nel testo non cambia il risultato', () {
      // I matcher possono produrre candidati duplicati/sovrapposti (es. il
      // compatto a 8 cifre e la forma con orario incollato): la selezione
      // deve restare idempotente.
      expect(
        parser.parse('24022027 24022027', now: corpusNow)?.date,
        DateTime(2027, 2, 24),
      );
      expect(
        parser.parse('31/07202617:45', now: corpusNow)?.date,
        DateTime(2026, 7, 31),
      );
    });

    test('il compatto valida il giorno rispetto al mese e all\'anno', () {
      // 2028 e' bisestile, 2027 no: la validazione non deve arrotondare.
      expect(
        parser.parse('29022028', now: corpusNow)?.date,
        DateTime(2028, 2, 29),
      );
      expect(parser.parse('29022027', now: corpusNow), isNull);
    });

    test('giorno o mese pari a zero non sono date', () {
      expect(parser.parse('00012027', now: corpusNow), isNull);
      expect(parser.parse('01002027', now: corpusNow), isNull);
    });

    test('un run di cifre piu\' lungo di 8 non e\' un candidato compatto', () {
      // Il vincolo  e' cio' che tiene fuori i codici a barre.
      expect(parser.parse('1234567890123456', now: corpusNow), isNull);
    });

    test('la forma separata da spazi rifiuta l\'anno a 2 cifre', () {
      expect(parser.parse('13 10 26', now: corpusNow), isNull);
      expect(
        parser.parse('13 10 2026', now: corpusNow)?.date,
        DateTime(2026, 10, 13),
      );
    });
  });
}
