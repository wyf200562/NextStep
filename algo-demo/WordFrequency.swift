//
//  WordFrequency.swift — NextStep / algo demo
//  一个可直接运行的小型文本词频统计程序。
//
//  算法思路
//  1. 逐字符扫描文本，把连续字母/数字切成单词并统一转小写，得到词序列。
//  2. 用 Dictionary（Swift 的 HashMap）累计每个单词出现的次数。
//  3. 把 (单词, 次数) 装入 Array（Swift 的 ArrayList），按次数降序、单词升序排序。
//  4. 取前 N 个输出，并报告总词数与去重后的词数。
//
//  复杂度（n = 字符数，k = 不同单词数，N = 展示条数）
//  - 时间：O(n + k log k)，扫描与计数是线性的，排序是主要开销。
//  - 空间：O(n + k)，输入文本占 O(n)，哈希表与结果数组占 O(k)。
//
//  运行：swift WordFrequency.swift [文本文件] [--top N]
//  不传文件时使用内置示例文本；默认输出前 10 个词。
//

import Foundation

// MARK: - 命令行参数

struct Options {
    var filePath: String?
    var top: Int = 10
    /// 解析 `[文件路径] [--top N]`；参数不合法时返回 nil，由调用方打印用法。
    static func parse(_ arguments: [String]) -> Options? {
        var options = Options()
        var index = 0
        while index < arguments.count {
            switch arguments[index] {
            case "--top":
                guard index + 1 < arguments.count, let value = Int(arguments[index + 1]),
                      value > 0 else { return nil }
                options.top = value
                index += 2
            case "-h", "--help":
                return nil
            default:
                options.filePath = arguments[index]
                index += 1
            }
        }
        return options
    }
}

func printUsage() {
    print("用法: swift WordFrequency.swift [文本文件] [--top N]\n"
        + "  文本文件  可选；省略时使用内置示例文本\n"
        + "  --top N   可选；输出前 N 个高频词，默认 10")
}

// MARK: - 示例文本与停用词

let sampleText = """
NextStep helps you track every application in one place. Apply with confidence,
review each application, and prepare for every interview. A good application
tells a clear story: the role, the skills, and the impact. Track the deadline,
review the match, and keep the interview notes close. NextStep keeps your
applications local, private, and easy to review. A clear process makes every
application easier to finish, and every interview easier to prepare for.
"""
/// 过滤高频虚词，让统计结果更接近“内容词”。真实场景可换成可配置词典。
let stopWords: Set<String> = [
    "a", "an", "and", "are", "as", "at", "be", "by", "for", "from", "has", "have",
    "in", "is", "it", "its", "of", "on", "or", "that", "the", "their", "them", "then",
    "they", "this", "to", "was", "were", "with", "you", "your", "we", "our", "us", "i",
    "not", "but", "so", "if", "into", "than", "will", "can", "each", "every", "helps",
]

// MARK: - 核心算法

/// 把文本切成小写单词：连续字母或数字算一个词，标点与空白都是分隔符。
func tokenize(_ text: String) -> [String] {
    var words: [String] = []
    var current = ""

    for character in text.lowercased() {
        if character.isLetter || character.isNumber {
            current.append(character)
        } else if !current.isEmpty {
            words.append(current)
            current = ""
        }
    }

    if !current.isEmpty {
        words.append(current)
    }
    return words
}

/// HashMap 计数：词 -> 出现次数。
func countWords(in words: [String]) -> [String: Int] {
    var counts: [String: Int] = [:]
    for word in words {
        counts[word, default: 0] += 1
    }
    return counts
}

struct WordCount {
    let word: String
    let count: Int
}

/// ArrayList 排序：次数降序；次数相同按单词字典序升序，保证结果稳定可复现。
func rankWords(_ counts: [String: Int], top: Int) -> [WordCount] {
    let entries = counts.map { WordCount(word: $0.key, count: $0.value) }
    let sorted = entries.sorted { lhs, rhs in
        if lhs.count != rhs.count {
            return lhs.count > rhs.count
        }
        return lhs.word < rhs.word
    }
    return Array(sorted.prefix(top))
}

// MARK: - 输出

func formatReport(
    _ topWords: [WordCount],
    totalWords: Int,
    uniqueWords: Int,
    limit: Int
) -> String {
    var lines = ["词频统计（已过滤常见停用词）", String(repeating: "=", count: 46)]

    guard totalWords > 0 else {
        lines.append("没有读到可统计的单词。")
        return lines.joined(separator: "\n")
    }

    let width = topWords.map(\.word.count).max() ?? 0
    for (index, entry) in topWords.enumerated() {
        let rank = String(repeating: " ", count: max(0, 2 - String(index + 1).count)) + String(index + 1)
        let paddedWord = entry.word + String(repeating: " ", count: max(0, width - entry.word.count))
        let bar = String(repeating: "█", count: min(entry.count, 40))
        let count = String(format: "%3d", entry.count)
        lines.append("\(rank). \(paddedWord)  \(count)  \(bar)")
    }

    lines.append("")
    lines.append("总词数: \(totalWords)    去重后: \(uniqueWords)    展示前 \(limit) 个")
    return lines.joined(separator: "\n")
}

func loadText(path: String?) -> String? {
    guard let path = path else { return sampleText }
    do {
        return try String(contentsOfFile: path, encoding: .utf8)
    } catch {
        FileHandle.standardError.write(Data("读取失败 \(path): \(error)\n".utf8))
        return nil
    }
}

// MARK: - 入口

func main() {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let options = Options.parse(arguments) else {
        printUsage()
        exit(2)
    }
    guard let text = loadText(path: options.filePath) else {
        exit(1)
    }

    let words = tokenize(text).filter { !stopWords.contains($0) }
    let counts = countWords(in: words)
    let topWords = rankWords(counts, top: options.top)

    print(formatReport(topWords, totalWords: words.count,
                       uniqueWords: counts.count, limit: options.top))
}

main()
