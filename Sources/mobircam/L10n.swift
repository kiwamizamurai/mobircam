import Foundation
import MobirKit

enum Language: String, CaseIterable, Identifiable {
    case ja, en, zh, ko

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ja: return "日本語"
        case .en: return "English"
        case .zh: return "简体中文"
        case .ko: return "한국어"
        }
    }

    static var system: Language {
        let preferred = Locale.preferredLanguages.first ?? "en"
        return allCases.first { preferred.hasPrefix($0.rawValue) } ?? .en
    }
}

enum Message {
    case connecting, calibrating
    case notFound, noInterface, noVideo, readFailed, badData, noShutter, noReference
    case iron, whiteHot, blackHot, rainbow
    case center, minimum, maximum, estimated
    case palette, mirror, flip, markers, unit, language
    case camera, settings, calibrate, save, copy, copyImage, freeze, resume, saveFailed
    case saved, usage

    init(_ error: CameraError) {
        switch error {
        case .notFound: self = .notFound
        case .noInterface: self = .noInterface
        case .noVideo: self = .noVideo
        case .calibrationReadFailed: self = .readFailed
        case .invalidCalibration: self = .badData
        case .shutterDidNotClose: self = .noShutter
        case .noReferenceFrame: self = .noReference
        }
    }

    // 順番は ja, en, zh, ko
    private var texts: [String] {
        switch self {
        case .connecting: return ["接続しています", "Connecting…", "正在连接", "연결 중"]
        case .calibrating: return ["補正しています", "Calibrating…", "正在校正", "보정 중"]
        case .notFound: return ["カメラが見つかりません。接続してください", "Camera not found. Please plug it in", "找不到相机，请插入", "카메라가 없습니다. 연결해 주세요"]
        case .noInterface: return ["カメラを開けません", "Cannot open the camera", "无法打开相机", "카메라를 열 수 없습니다"]
        case .noVideo: return ["映像が届きません。抜き差ししてください", "No video. Please replug the camera", "没有图像，请重新插拔", "영상이 없습니다. 다시 꽂아 주세요"]
        case .readFailed: return ["設定値を読めません", "Cannot read calibration data", "无法读取校准数据", "보정 데이터를 읽을 수 없습니다"]
        case .badData: return ["設定値が異常です", "Invalid calibration data", "校准数据异常", "보정 데이터가 잘못되었습니다"]
        case .noShutter: return ["シャッターが閉じません", "The shutter did not close", "快门没有关闭", "셔터가 닫히지 않습니다"]
        case .noReference: return ["補正の画像を撮れません", "Cannot capture the reference frame", "无法采集参考帧", "기준 영상을 찍을 수 없습니다"]
        case .iron: return ["アイアン", "Iron", "铁红", "아이언"]
        case .whiteHot: return ["白が高温", "White hot", "白热", "백열"]
        case .blackHot: return ["黒が高温", "Black hot", "黑热", "흑열"]
        case .rainbow: return ["レインボー", "Rainbow", "彩虹", "레인보우"]
        case .center: return ["中央", "Center", "中心", "중앙"]
        case .minimum: return ["最低", "Min", "最低", "최저"]
        case .maximum: return ["最高", "Max", "最高", "최고"]
        case .estimated: return ["推定値", "estimated", "估算值", "추정값"]
        case .palette: return ["配色", "Palette", "配色", "색상"]
        case .mirror: return ["左右反転", "Mirror", "左右翻转", "좌우 반전"]
        case .flip: return ["上下反転", "Flip", "上下翻转", "상하 반전"]
        case .markers: return ["最高・最低の位置", "Hot/cold spots", "最高最低点", "최고·최저 위치"]
        case .unit: return ["単位", "Unit", "单位", "단위"]
        case .language: return ["言語", "Language", "语言", "언어"]
        case .camera: return ["カメラ", "Camera", "相机", "카메라"]
        case .settings: return ["設定", "Settings", "设置", "설정"]
        case .calibrate: return ["補正", "Calibrate", "校正", "보정"]
        case .save: return ["保存", "Save", "保存", "저장"]
        case .copy: return ["コピー", "Copy", "复制", "복사"]
        case .copyImage: return ["画像をコピー", "Copy image", "复制图像", "이미지 복사"]
        case .freeze: return ["静止", "Freeze", "定格", "정지"]
        case .resume: return ["再開", "Resume", "继续", "재개"]
        case .saveFailed: return ["保存できません", "Could not save", "保存失败", "저장할 수 없습니다"]
        case .saved: return ["保存しました", "Saved", "已保存", "저장했습니다"]
        case .usage: return [
            "使い方: mobircam snap <file.png>", "Usage: mobircam snap <file.png>",
            "用法: mobircam snap <file.png>", "사용법: mobircam snap <file.png>",
        ]
        }
    }

    func text(_ language: Language) -> String {
        texts[Language.allCases.firstIndex(of: language)!]
    }
}
