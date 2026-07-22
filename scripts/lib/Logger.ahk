#Requires AutoHotkey v2.0

class Logger {
    __New(logDirectory, filePrefix := "orchestrator") {
        this.logDirectory := logDirectory
        this.filePrefix := filePrefix

        if !DirExist(this.logDirectory) {
            DirCreate(this.logDirectory)
        }

        dateStamp := FormatTime(, "yyyy-MM-dd")

        this.logPath :=
            this.logDirectory
            . "\"
            . this.filePrefix
            . "-"
            . dateStamp
            . ".log"
    }

    Info(message) {
        this.Write("INFO", message)
    }

    Warning(message) {
        this.Write("WARN", message)
    }

    Error(message) {
        this.Write("ERROR", message)
    }

    Debug(message) {
        this.Write("DEBUG", message)
    }

    Write(level, message) {
        timestamp := FormatTime(, "yyyy-MM-dd HH:mm:ss")

        normalizedMessage := StrReplace(message, "`r", "")
        normalizedMessage := StrReplace(normalizedMessage, "`n", " | ")

        line :=
            timestamp
            . " ["
            . level
            . "] "
            . normalizedMessage
            . "`n"

        try {
            FileAppend(line, this.logPath, "UTF-8")
        } catch Error as err {
            OutputDebug(
                "Logger failure: "
                . err.Message
                . "`nOriginal entry: "
                . line
            )
        }
    }
}