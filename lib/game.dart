import 'dart:collection';
import 'dart:math';
import 'package:legal_wordle_words/legal_wordle_words.dart';

const List<String> allLegalGuesses = [...legalWords, ...legalGuesses];
const defaultNumGuesses = 5;

enum HitType { none, hit, partial, miss, removed }

typedef Letter = ({String char, HitType type});

//comment cause I don't want to delete it
// const legalWords = <String>["aback", "abase", "abate", "abbey", "abbot"];

// const legalGuesses = <String>[/// Legal guesses minus legal wordles
//   "aback"
//   "abase",
//   "abate",
//   "abbey",
//   "abbot",
//   "abhor",
//   "abide"
//   "abled",
//   "abode",
//   "abort", 
// ];

/// This class holds game state for a single round of Bulls and Cows,
/// and exposes methods that a UI would need to manage the game state.
///
/// On it's own, this class won't manage a game. For example, it won't
/// call [startGame] on it's own. It assumes that a client will use it's
/// methods to progress through a game.

class Game {
  Game({this.numAllowedGuesses = defaultNumGuesses, this.seed}){
    _wordToGuess = seed == null ? Word.random() : Word.fromSeed(seed!);
    _guesses = List<Word>.filled(numAllowedGuesses, Word.empty());
  }
  late final int numAllowedGuesses;
  late List<Word> _guesses;
  late Word _wordToGuess;
  int? seed;

  Word get hiddenWord => _wordToGuess;

  UnmodifiableListView<Word> get guesses => UnmodifiableListView(_guesses);

  Word get previousGuess{
    final index = _guesses.lastIndexWhere((word) => word.isNotEmpty);
    return index == -1? Word.empty() : _guesses[index];
  }
  int get activeIndex {
    return _guesses.indexWhere((word) => word.isEmpty);
  }
  int get guessesRemnaining{
    if (activeIndex == -1) return 0;
    return numAllowedGuesses - activeIndex;
  }
  void resetGame(){
    _wordToGuess = seed == null? Word.random() : Word.fromSeed(seed!);
    _guesses = List<Word>.filled(numAllowedGuesses, Word.empty());
  }

  Word guess(String guess){  // Most common entry-point for handling guess logic.
  // For finer control over logic, use other methods such as [isGuessLegal]
  // and [matchGuess]
    final result = matchGuessOnly(guess);
    addGuessToList(result);
    return result;
  }
  bool get diWin {
    if (_guesses.first.isEmpty) return false;

    for (var letter in previousGuess){
      if (letter.type != HitType.hit) return false;
    }
    return true;
  }
  bool get didLose => guessesRemnaining == 0 && !diWin;

  bool isGuessLegal(String guess){
    return Word.fromString(guess).isLegalGuess;
  }

  Word matchGuessOnly(String guess){
    var hiddenCopy = Word.fromString(_wordToGuess.toString());
    return Word.fromString(guess).evaluateGuess(hiddenCopy);
  }
  void addGuessToList(Word guess){
    final i = _guesses.indexWhere((word) => word.isEmpty);
    _guesses[i] = guess;
  }
}

class Word with IterableMixin<Letter>{
  Word(this._letters);

  factory Word.empty(){
    return Word(List.filled(5, (char: '', type: HitType.none)));
  }

  factory Word.fromString(String guess){
    var list = guess.toLowerCase().split('');
    var letters = list
        .map((String char) => (char: char, type: HitType.none))
        .toList();
    return Word(letters);
  }
  factory Word.random(){
    var rand = Random();
    var nextWord = legalWords[rand.nextInt(legalWords.length)];
    return Word.fromString(nextWord);
  }
  factory Word.fromSeed(int seed){
    return Word.fromString(legalWords[seed % legalWords.length]);
  }
  final List<Letter> _letters;

  @override
  Iterator<Letter> get iterator => _letters.iterator;

  @override
  bool get isEmpty {
    return every((letter) => letter.char.isEmpty);
  }
  bool get isNotEmpty => !isEmpty;

  Letter operator [](int i) => _letters[i];
  operator []=(int i, Letter value) => _letters[i] = value;

  @override
  String toString() {
    return _letters.map((Letter c) => c.char).join().trim();
  }
  String toStringVerbose(){
    return _letters.map((l) => '${l.char} - (${l.type})').join('\n');
  }
}

extension WordUtils on Word{
  bool get isLegalGuess{
    if (!allLegalGuesses.contains(toString())){
      return false;
    }
    return true;
  }

  Word evaluateGuess(Word other){
    assert(isLegalGuess);

    for(var i = 0; i <  length; i++){
      if (other[i].char == this[i].char){
        this[i] = (char: this[i].char, type: HitType.hit);
        other[i] = (char: other[i].char, type: HitType.removed);
      }
    }
    for (var i = 0; i < length; i++){
      Letter targetLetter = other[i];
      if(targetLetter.type != HitType.none) continue;

      for(var j = 0; j < length; j++){
        Letter guessedLetter = this[j];
        if(guessedLetter.type != HitType.none) continue;

        if (guessedLetter.char == targetLetter.char){
          this[j] = (char: guessedLetter.char, type: HitType.partial);
          other[i] = (char: targetLetter.char, type: HitType.removed);
          break;
        }
      }
    }
    for (var i = 0; i < length; i++){
      if(this[i].type == HitType.none){
        this[i] = (char: this[i].char, type: HitType.miss);
      }
    }
    return this;
  }
}