package kr.co.teeq.api.log.core.constant;

/**
 * 로그를 남기는 서버 종류. 볼륨 하위 디렉터리 이름과 로그 파일 이름의 접두사를 종류별로 정한다.
 */
public enum LogSource {

    BACKEND("backend", "teeq-backend"),
    AI("ai", "teeq-ai");

    private final String directoryName;
    private final String filePrefix;

    LogSource(String directoryName, String filePrefix) {
        this.directoryName = directoryName;
        this.filePrefix = filePrefix;
    }

    public String directoryName() {
        return directoryName;
    }

    public String filePrefix() {
        return filePrefix;
    }

}
