require "./theme"
require "./format_utils"

module FFF
  # PreviewPanel — Side panel showing directory contents or file preview.
  # Activated via FFF_PREVIEW=1 env or config.json "preview": true.
  # Minimum terminal width: 80 columns. Below that, preview is hidden.
  class PreviewPanel
    MIN_WIDTH            =  80
    MAX_PANEL_W          =  50
    PANEL_RATIO          = 0.4
    TEXT_FILE_EXTENSIONS = {".txt", ".cr", ".sh", ".py", ".js", ".ts", ".json", ".yaml", ".yml",
                            ".md", ".html", ".css", ".xml", ".rb", ".go", ".rs", ".c", ".h",
                            ".cpp", ".hpp", ".java", ".php", ".swift", ".kt", ".toml", ".env",
                            ".log", ".csv", ".sql", ".lua", ".ex", ".exs"}

    @cached_path : String
    @cached_entries : Array(String)
    @cached_is_dir : Hash(String, Bool)
    @cached_file_lines : Hash(String, Array(String))
    @cached_file_order : Array(String)
    @preview_width_config : String?

    # LRU cap for previewed text files: without it every previewed file keeps
    # ~terminal-height lines in memory for the whole process lifetime.
    MAX_CACHED_FILES = 16

    def initialize(@preview_width_config : String? = nil)
      @cached_path = ""
      @cached_entries = [] of String
      @cached_is_dir = Hash(String, Bool).new
      @cached_file_lines = Hash(String, Array(String)).new
      @cached_file_order = [] of String
    end

    # Number of files currently held in the text-lines cache (for tests/monitoring).
    def cached_file_lines_size : Int32
      @cached_file_lines.size
    end

    # LRU-style access to cached text lines: most recently used path moves to
    # the end of @cached_file_order; the oldest entry is evicted past the cap.
    private def cached_lines_for(path : String, max_lines : Int32) : Array(String)
      if lines = @cached_file_lines[path]?
        @cached_file_order.delete(path)
        @cached_file_order << path
        return lines
      end

      lines = read_file_lines(path, max_lines - 2)
      @cached_file_lines[path] = lines
      @cached_file_order << path
      while @cached_file_order.size > MAX_CACHED_FILES
        oldest = @cached_file_order.shift
        @cached_file_lines.delete(oldest)
      end
      lines
    end

    # Calculate panel width. Returns 0 if terminal is too narrow.
    # Supports preview_width config: "40%" (ratio), "30" (absolute cols), nil (default 40% capped at 50)
    # Cap applies to default only — explicit user config is respected as-is.
    def panel_width(term_width : Int32) : Int32
      return 0 if term_width < MIN_WIDTH

      if cfg = @preview_width_config
        if cfg.ends_with?('%')
          (term_width * (cfg[0..-2].to_f / 100.0)).to_i
        else
          cfg.to_i
        end
      else
        {(term_width * PANEL_RATIO).to_i, MAX_PANEL_W}.min
      end
    end

    # Calculate left panel (file list) width
    def list_width(term_width : Int32) : Int32
      pw = panel_width(term_width)
      return term_width if pw == 0
      term_width - pw - 1 # -1 for divider
    end

    # Check if preview should be active
    def active?(term_width : Int32) : Bool
      panel_width(term_width) > 0
    end

    # Get preview entries for a path (cached)
    def entries_for(path : String) : Array(String)
      return @cached_entries if path == @cached_path

      # Invalidate the cache whenever the path changes. This MUST happen before
      # the directory check below — otherwise a non-directory path (e.g. a file
      # that was just deleted, or a symlink target) leaks the previous
      # directory's stale entries into the preview panel.
      @cached_entries = [] of String
      @cached_is_dir.clear
      @cached_path = path

      return @cached_entries unless File.directory?(path)

      raw = Dir.entries(path).reject { |e| e == "." || e == ".." }
      dir_flags = raw.map { |e| File.join(path, e) }
      raw.each_with_index do |e, i|
        @cached_is_dir[dir_flags[i]] = File.directory?(dir_flags[i])
      end
      sorted = raw.each_with_index.to_a.sort_by { |e, i| is_dir = @cached_is_dir[dir_flags[i]] ? 0 : 1; name = e.downcase; {is_dir, name} }.map(&.[0])
      @cached_entries = sorted.first(50).map { |e| File.join(path, e) }
    end

    # Draw the preview panel
    def draw(term_width : Int32, term_height : Int32, path : String?, theme : Theme,
             start_row : Int32, end_row : Int32)
      pw = panel_width(term_width)
      return if pw == 0 || path.nil?

      start_col = term_width - pw
      divider_col = start_col - 1

      # The text-lines cache is intentionally NOT cleared here: it is
      # LRU-bounded (MAX_CACHED_FILES) and persists across draws so repeated
      # previews don't re-read the file from disk every frame (same accepted
      # staleness tradeoff as the renderer's @color_cache). The content-area
      # wipe below ran on every draw before as well — the old code reset
      # @cached_path to "" so its path != @cached_path guard always fired,
      # which also made the ||= line-cache lookup a guaranteed miss.
      (start_row + 1..end_row).each do |row|
        print "\e[#{row};#{start_col + 1}H"
        print "\e[K"
      end

      # Draw vertical divider
      (start_row..end_row).each do |row|
        print "\e[#{row + 1};#{divider_col + 1}H"
        print Theme.fg("│", theme.preview_border)
      end

      # Draw header
      name = File.basename(path)
      header = name.size > pw - 2 ? name[0...pw - 2] : name
      print "\e[#{start_row + 1};#{start_col + 1}H"
      print "\e[K"
      print Theme.fg_bold(" #{header}", theme.preview_header)
      remaining = pw - header.size - 1
      print " " * remaining if remaining > 0

      # Draw entries
      if File.directory?(path)
        draw_directory_preview(path, theme, start_row + 1, end_row, start_col, pw)
      else
        draw_file_preview(path, theme, start_row + 1, end_row, start_col, pw)
      end
    end

    private def draw_directory_preview(path : String, theme : Theme,
                                       start_row : Int32, end_row : Int32,
                                       start_col : Int32, width : Int32)
      entries = entries_for(path)
      max_lines = end_row - start_row

      entries.each_with_index do |entry, i|
        break if i >= max_lines
        row = start_row + i + 1
        print "\e[#{row};#{start_col + 1}H"
        print "\e[K"

        name = File.basename(entry)
        is_dir = @cached_is_dir[entry]? || false

        icon = ""
        suffix = ""
        if is_dir
          icon = " "
          suffix = "/"
          color = theme.dir_color
        else
          color = theme.dim
        end

        display = " #{icon}#{name}#{suffix}"
        if display.size > width
          display = display[0...width]
        end
        padding = width - display.size
        padding = 0 if padding < 0

        print "\e[#{row};#{start_col + 1}H"
        print "\e[K"
        print Theme.fg(display, color)
        print " " * padding if padding > 0
      end

      # Clear remaining lines
      lines_used = {entries.size, max_lines}.min
      ((lines_used + 1)..max_lines).each do |i|
        row = start_row + i
        print "\e[#{row + 1};#{start_col + 1}H"
        print " " * width
      end
    end

    private def draw_file_preview(path : String, theme : Theme,
                                  start_row : Int32, end_row : Int32,
                                  start_col : Int32, width : Int32)
      max_lines = end_row - start_row

      begin
        info = File.info(path)
        size_str = FormatUtils.human_size(info.size)

        info_line = " #{size_str}  #{format_time(info.modification_time)}"
        info_line = info_line[0...width] if info_line.size > width
        print "\e[#{start_row + 1};#{start_col + 1}H"
        print "\e[K"
        print Theme.fg(info_line, theme.dim)

        print "\e[#{start_row + 2};#{start_col + 1}H"
        print "\e[K"
        sep = " " + "─" * {width - 2, 0}.max + " "
        sep = sep[0...width] if sep.size > width
        print Theme.fg(sep, theme.border)

        ext = File.extname(path).downcase

        if TEXT_FILE_EXTENSIONS.includes?(ext)
          render_text_content(path, theme, start_row, end_row, start_col, width, max_lines)
        else
          render_binary_message(theme, start_row, end_row, start_col, width)
        end
      rescue
        render_error(theme, start_row, end_row, start_col, width)
      end
    end

    private def render_text_content(path : String, theme : Theme,
                                    start_row : Int32, end_row : Int32,
                                    start_col : Int32, width : Int32,
                                    max_lines : Int32)
      lines = cached_lines_for(path, max_lines)
      line_idx = 0
      visible_width = {width - 1, 1}.max

      lines.each do |line|
        break if line_idx >= max_lines - 2
        row = start_row + line_idx + 3
        print "\e[#{row};#{start_col + 1}H"
        print "\e[K"
        visible = line.size > visible_width - 1 ? " #{line[0...visible_width - 1]}" : " #{line}"
        padding = visible_width - visible.size
        padding = 0 if padding < 0
        print Theme.fg(visible, theme.dim)
        print " " * padding if padding > 0
        line_idx += 1
      end
      clear_remaining_lines(start_row, end_row, start_col, width, line_idx + 3)
    end

    private def render_binary_message(theme : Theme,
                                      start_row : Int32, end_row : Int32,
                                      start_col : Int32, width : Int32)
      print "\e[#{start_row + 3};#{start_col + 1}H"
      bin_msg = " [binary file]"
      bin_msg = bin_msg[0...width]
      print Theme.fg(bin_msg, theme.dim)
      clear_remaining_lines(start_row, end_row, start_col, width, 4)
    end

    private def render_error(theme : Theme,
                             start_row : Int32, end_row : Int32,
                             start_col : Int32, width : Int32)
      print "\e[#{start_row + 1};#{start_col + 1}H"
      err_msg = " [cannot read]"
      print Theme.fg(err_msg, theme.error)
      clear_remaining_lines(start_row, end_row, start_col, width, 2)
    end

    private def clear_remaining_lines(start_row : Int32, end_row : Int32,
                                      start_col : Int32, width : Int32,
                                      from_line : Int32)
      max_lines = end_row - start_row
      (from_line..max_lines).each do |i|
        row = start_row + i
        print "\e[#{row};#{start_col + 1}H"
        print "\e[K"
        print " " * width
      end
    end

    def read_file_lines(path : String, max_lines : Int32) : Array(String)
      lines = [] of String
      File.each_line(path) do |line|
        break if lines.size >= max_lines
        lines << line
      end
      lines
    rescue
      [] of String
    end

    private def format_time(time : Time) : String
      FormatUtils.format_time_detailed(time)
    end
  end
end
